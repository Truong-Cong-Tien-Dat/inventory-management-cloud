import * as productRepository from '../repositories/product.repository.js';
import sharp from 'sharp';
import { toProduct } from '../utils/serializers.js';
import {
  imageDimensionsExceeded,
  imageNotFound,
  imageNotConfigured,
  imageProcessingFailed,
  imageTypeNotAllowed,
  imageTooLarge,
  productNotFound,
} from '../utils/errors.js';

// File-signature (magic bytes) detection. The declared MIME type of a multipart
// part is client-controlled and never trusted; the first bytes decide whether
// the payload is one of the three allowed raster formats. SVG is impossible
// here because it is ASCII text and matches no signature below.
const JPEG_SIGNATURE = [0xff, 0xd8, 0xff];
const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

const SIGNATURE_CHECKS = [
  { mime: 'image/jpeg', test: (buffer) => matchesPrefix(buffer, JPEG_SIGNATURE) },
  { mime: 'image/png', test: (buffer) => buffer.subarray(0, 8).equals(PNG_SIGNATURE) },
  {
    mime: 'image/webp',
    test: (buffer) =>
      buffer.subarray(0, 4).toString('latin1') === 'RIFF' &&
      buffer.subarray(8, 12).toString('latin1') === 'WEBP',
  },
];

function matchesPrefix(buffer, signature) {
  return buffer.length >= signature.length &&
    signature.every((byte, index) => buffer[index] === byte);
}

export function detectImageMime(buffer) {
  if (!buffer || buffer.length < 12) return null;
  const match = SIGNATURE_CHECKS.find((check) => check.test(buffer));
  return match?.mime ?? null;
}

export async function prepareDatabaseImage(buffer, config) {
  const declaredByBytes = detectImageMime(buffer);
  if (!declaredByBytes) throw imageTypeNotAllowed();
  try {
    const image = sharp(buffer, { limitInputPixels: config.maxPixels ** 2 });
    const metadata = await image.metadata();
    const actualMime = `image/${metadata.format}`;
    if (actualMime !== declaredByBytes || !metadata.width || !metadata.height) {
      throw imageTypeNotAllowed();
    }
    if (metadata.width > config.maxPixels || metadata.height > config.maxPixels) {
      throw imageDimensionsExceeded(config.maxPixels);
    }
    const optimized = await image.rotate().resize({
      width: 1200,
      height: 1200,
      fit: 'inside',
      withoutEnlargement: true,
    }).webp({ quality: 78, effort: 4 }).toBuffer();
    if (optimized.length > config.maxBytes) throw imageTooLarge(config.maxBytes);
    return { mime: 'image/webp', bytes: optimized };
  } catch (error) {
    if (error?.code?.startsWith('IMAGE_')) throw error;
    throw imageTypeNotAllowed();
  }
}

function toDataUri(mime, buffer) {
  return `data:${mime};base64,${buffer.toString('base64')}`;
}

async function destroyAsset(cloudinary, publicId) {
  // Best-effort cleanup: DB is the source of truth, so a failed Cloudinary
  // delete must never fail the request. Orphans are logged for manual/cron
  // cleanup (only the public_id is logged, never credentials).
  try {
    await cloudinary.uploader.destroy(publicId);
    return true;
  } catch (error) {
    console.warn(
      `[image] orphaned Cloudinary asset could not be deleted: ${publicId}` +
        ` (${error?.message ?? 'unknown error'})`,
    );
    return false;
  }
}

function requireCloudinary(cloudinary) {
  if (!cloudinary) {
    throw imageNotConfigured();
  }
}

async function uploadToCloudinary(cloudinary, config, { mime, buffer, oldPublicId }) {
  let result;
  try {
    result = await cloudinary.uploader.upload(toDataUri(mime, buffer), {
      folder: config.cloudinaryFolder,
      resource_type: 'image',
    });
  } catch (error) {
    console.warn(`[image] Cloudinary upload failed: ${error?.message ?? 'unknown error'}`);
    throw imageProcessingFailed();
  }

  if (
    !result?.public_id ||
    !result?.secure_url ||
    typeof result.width !== 'number' ||
    typeof result.height !== 'number'
  ) {
    // Unexpected upload result: treat as processing failure and clean up.
    if (result?.public_id) {
      await destroyAsset(cloudinary, result.public_id);
    }
    throw imageProcessingFailed();
  }

  if (result.width > config.maxPixels || result.height > config.maxPixels) {
    await destroyAsset(cloudinary, result.public_id);
    throw imageDimensionsExceeded(config.maxPixels);
  }

  // Old asset is intentionally NOT deleted here: the DB update has not
  // happened yet, and deleting first would break the old URL if the DB
  // write fails (DB-first policy, see docs/PHASE7_PRODUCT_IMAGES_PLAN.md §6).
  return { publicId: result.public_id, imageUrl: result.secure_url, oldPublicId };
}

// Upload (or replace) the image of an active product. Sequence per plan §6:
// validate -> upload new asset -> DB update -> (on success) delete old asset,
// (on DB failure) delete the just-uploaded asset and rethrow.
export async function uploadImage(db, cloudinary, config, id, file) {
  const row = await productRepository.findActiveProductById(db, id);
  if (!row) {
    throw productNotFound();
  }

  const mime = detectImageMime(file.buffer);
  if (!mime || file.mimetype !== mime) {
    throw imageTypeNotAllowed();
  }

  if (config.storage === 'database') {
    const prepared = await prepareDatabaseImage(file.buffer, config);
    const saved = await productRepository.saveDatabaseImage(
      db, id, prepared.mime, prepared.bytes,
    );
    if (!saved) throw productNotFound();
    if (saved.oldPublicId && cloudinary) {
      await destroyAsset(cloudinary, saved.oldPublicId);
    }
    return getProductResponse(db, id);
  }

  requireCloudinary(cloudinary);

  const uploaded = await uploadToCloudinary(cloudinary, config, {
    mime,
    buffer: file.buffer,
    oldPublicId: row.image_public_id ?? null,
  });

  let saved;
  try {
    saved = await productRepository.setImage(db, id, {
      imageUrl: uploaded.imageUrl,
      publicId: uploaded.publicId,
    });
  } catch (error) {
    // Compensating delete: never leave the just-uploaded asset orphaned.
    await destroyAsset(cloudinary, uploaded.publicId);
    throw error;
  }

  if (!saved) {
    await destroyAsset(cloudinary, uploaded.publicId);
    throw productNotFound();
  }

  if (uploaded.oldPublicId && uploaded.oldPublicId !== uploaded.publicId) {
    await destroyAsset(cloudinary, uploaded.oldPublicId);
  }

  return getProductResponse(db, id);
}

// Remove the image of an active product. Sequence per plan §6:
// DB-first (metadata cleared) -> best-effort Cloudinary asset deletion.
export async function removeImage(db, cloudinary, id, config) {
  if (config.storage === 'database') {
    const removed = await productRepository.deleteDatabaseImage(db, id);
    if (!removed) throw productNotFound();
    if (removed.noImage) throw imageNotFound();
    if (removed.oldPublicId && cloudinary) {
      await destroyAsset(cloudinary, removed.oldPublicId);
    }
    return getProductResponse(db, id);
  }
  const row = await productRepository.findActiveProductById(db, id);
  if (!row) {
    throw productNotFound();
  }

  if (!row.image_url && !row.image_public_id) {
    throw imageNotFound();
  }

  const previousPublicId = row.image_public_id;
  const cleared = await productRepository.clearImage(db, id);
  if (!cleared) {
    throw productNotFound();
  }

  if (previousPublicId) {
    await destroyAsset(cloudinary, previousPublicId);
  }

  return getProductResponse(db, id);
}

export async function getDatabaseImage(db, id) {
  const image = await productRepository.getDatabaseImage(db, id);
  if (!image) throw imageNotFound();
  return image;
}

async function getProductResponse(db, id) {
  const fresh = await productRepository.findActiveProductById(db, id);
  if (!fresh) {
    throw productNotFound();
  }
  return toProduct(fresh);
}
