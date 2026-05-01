import s3 from "../configs/s3.js";
import { v4 as uuidv4 } from "uuid";

const DEFAULT_SIGNED_URL_TTL_SECONDS = Number(
   process.env.S3_PRESIGN_EXPIRES_SECONDS || 900
);

const normalizePrefix = (prefix) => String(prefix || "").replace(/^\/+|\/+$/g, "");

const sanitizeFileName = (fileName) =>
   String(fileName || "file").replace(/[^a-zA-Z0-9._-]/g, "_");

const buildObjectKey = (prefix, originalName) => {
   const cleanedPrefix = normalizePrefix(prefix);
   const safeName = sanitizeFileName(originalName);
   const key = `${uuidv4()}-${safeName}`;

   if (!cleanedPrefix) {
      return key;
   }

   return `${cleanedPrefix}/${key}`;
};

export const uploadFile = async ({ file, prefix }) => {
   const key = buildObjectKey(prefix, file.originalname);

   await s3
      .putObject({
         Bucket: process.env.S3_BUCKET,
         Key: key,
         Body: file.buffer,
         ContentType: file.mimetype,
      })
      .promise();

   return key;
};

export const generatePresignedGetUrl = async (
   objectKey,
   expiresIn = DEFAULT_SIGNED_URL_TTL_SECONDS
) => {
   if (!objectKey) {
      return null;
   }

   if (/^https?:\/\//i.test(objectKey)) {
      return objectKey;
   }

   return s3.getSignedUrlPromise("getObject", {
      Bucket: process.env.S3_BUCKET,
      Key: objectKey,
      Expires: expiresIn,
   });
};

export const deleteFileByKey = async (objectKey) => {
   if (!objectKey) {
      return;
   }

   await s3
      .deleteObject({
         Bucket: process.env.S3_BUCKET,
         Key: objectKey,
      })
      .promise();
};
