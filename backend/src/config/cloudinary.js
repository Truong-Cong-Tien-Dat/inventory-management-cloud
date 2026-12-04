import { v2 as cloudinarySdk } from 'cloudinary';
import { isCloudinaryConfigured } from './image.js';

// Builds the server-side Cloudinary client. Credentials live only in backend
// environment variables (Render env vars in production); they are never sent
// to the frontend and never logged. Returns null when not configured so the
// feature can stay dormant without crashing startup.
export function createCloudinaryClient(config) {
  if (!isCloudinaryConfigured(config)) {
    return null;
  }

  cloudinarySdk.config({
    cloud_name: config.cloudName,
    api_key: config.apiKey,
    api_secret: config.apiSecret,
    secure: true,
  });

  return cloudinarySdk;
}
