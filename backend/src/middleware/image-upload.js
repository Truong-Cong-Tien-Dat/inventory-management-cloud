import multer from 'multer';
import { imageRequired, imageTooLarge } from '../utils/errors.js';

// Multipart handling for image uploads. Memory storage only (Render's
// filesystem is ephemeral and nothing image-related should touch disk).
export function createImageUploadMiddleware(config) {
  const upload = multer({
    storage: multer.memoryStorage(),
    limits: {
      fileSize: config.maxBytes,
      files: 1,
      fields: 0,
    },
  });

  return function imageUpload(req, res, next) {
    upload.single('image')(req, res, (error) => {
      if (error) {
        if (error instanceof multer.MulterError) {
          if (error.code === 'LIMIT_FILE_SIZE') {
            return next(imageTooLarge(config.maxBytes));
          }
          if (error.code === 'LIMIT_UNEXPECTED_FILE') {
            return next(imageRequired());
          }
          return next(imageRequired());
        }
        return next(error);
      }

      if (!req.file) {
        return next(imageRequired());
      }

      return next();
    });
  };
}
