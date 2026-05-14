import express from "express";
import booksController, { upload as booksUpload } from "../controllers/BooksController.js";
import authorsController, { upload as authorsUpload } from "../controllers/AuthorsController.js";
import { handleImageUploadError } from "../middleware/imageUpload.js";

const router = express.Router();

router.get("/authors", authorsController.get);
router.post(
   "/authors",
   authorsUpload.single("image"),
   handleImageUploadError,
   authorsController.create
);
router.put(
   "/authors/:id",
   authorsUpload.single("image"),
   handleImageUploadError,
   authorsController.update
);
router.delete("/authors/:id", authorsController.delete);

router.get("/books", booksController.get);
router.post(
   "/books",
   booksUpload.single("image"),
   handleImageUploadError,
   booksController.create
);
router.put(
   "/books/:id",
   booksUpload.single("image"),
   handleImageUploadError,
   booksController.update
);
router.delete("/books/:id", booksController.delete);

export default router;
