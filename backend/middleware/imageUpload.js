import multer from "multer";

export const MAX_IMAGE_SIZE_BYTES = 5 * 1024 * 1024;

const imageUpload = multer({
   storage: multer.memoryStorage(),
   limits: {
      fileSize: MAX_IMAGE_SIZE_BYTES,
   },
   fileFilter: (_req, file, callback) => {
      if (!file.mimetype || !file.mimetype.startsWith("image/")) {
         const error = new Error("Only image files are allowed.");
         error.status = 400;
         callback(error);
         return;
      }

      callback(null, true);
   },
});

export const handleImageUploadError = (err, _req, res, next) => {
   if (err instanceof multer.MulterError && err.code === "LIMIT_FILE_SIZE") {
      return res.status(400).json({
         message: "Image file must be 5MB or smaller.",
      });
   }

   if (err.status === 400) {
      return res.status(400).json({
         message: err.message,
      });
   }

   return next(err);
};

export default imageUpload;
