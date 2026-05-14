import { Alert, Button, Table } from "antd";
import "./App.css";
import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import { IconEdit } from "./components/IconEdit";
import { IconDelete } from "./components/IconDelete";
import { IconView } from "./components/IconView";
import { Link } from "react-router-dom";
import { AddEditBookModal } from "./components/AddEditBookModal";
import { ViewBookModal } from "./components/ViewBookModal";
import { DeleteBookModal } from "./components/DeleteBookModal";
import { Book, BookDTO } from "./models/Books";
import { Author } from "./models/Author";
import { API_URL, getErrorMessage, readJson } from "./api";

type BookTableRow = BookDTO & {
   key: number;
   image: ReactNode;
   actions: ReactNode;
};

const columns = [
   {
      title: "ID",
      dataIndex: "id",
      key: "id",
   },
   {
      title: "Cover",
      dataIndex: "image",
      key: "image",
   },
   {
      title: "Title",
      dataIndex: "title",
      key: "title",
   },
   {
      title: "Description",
      dataIndex: "description",
      key: "description",
   },
   {
      title: "Release Date",
      dataIndex: "releaseDate",
      key: "releaseDate",
   },
   {
      title: "Author",
      dataIndex: "author",
      key: "author",
   },
   {
      title: "Created Date",
      dataIndex: "createdAt",
      key: "createdAt",
   },
   {
      title: "Updated Date",
      dataIndex: "updatedAt",
      key: "updatedAt",
   },
   {
      title: "Actions",
      dataIndex: "actions",
      key: "actions",
   },
];

function BooksPage() {
   const [books, setBooks] = useState<Book[]>([]);
   const [authors, setAuthors] = useState<Author[]>([]);
   const [dataSource, setDataSource] = useState<BookTableRow[]>([]);
   const [activeBook, setActiveBook] = useState<Book>();
   const [isAddEditModalOpen, setIsAddEditModalOpen] = useState(false);
   const [isViewModalOpen, setIsViewModalOpen] = useState(false);
   const [isDeleteModalOpen, setIsDeleteModalOpen] = useState(false);
   const [isSuccessAlertVisible, setIsSuccessAlertVisible] = useState(false);
   const [isErrorAlertVisible, setIsErrorAlertVisible] = useState(false);
   const [message, setMessage] = useState("");
   const [isEdit, setIsEdit] = useState(false);

   useEffect(() => {
      void fetchBooks();
      void fetchAuthors();
   }, []);

   useEffect(() => {
      formatBooksForDisplay(books);
      // eslint-disable-next-line react-hooks/exhaustive-deps
   }, [books]);

   const showSuccessAlert = (nextMessage: string) => {
      setMessage(nextMessage);
      setIsSuccessAlertVisible(true);

      setTimeout(() => {
         setIsSuccessAlertVisible(false);
      }, 5000);
   };

   const showErrorAlert = (error: unknown, fallback: string) => {
      setMessage(getErrorMessage(error, fallback));
      setIsErrorAlertVisible(true);

      setTimeout(() => {
         setIsErrorAlertVisible(false);
      }, 5000);
   };

   const fetchBooks = async () => {
      try {
         const response = await fetch(`${API_URL}/books`);
         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to fetch books."));
         }

         setBooks(Array.isArray(payload.books) ? payload.books : []);
      } catch (error) {
         console.log(error);
         showErrorAlert(error, "Unable to fetch books.");
      }
   };

   const fetchAuthors = async () => {
      try {
         const response = await fetch(`${API_URL}/authors`);
         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to fetch authors."));
         }

         setAuthors(Array.isArray(payload.authors) ? payload.authors : []);
      } catch (error) {
         console.log(error);
         showErrorAlert(error, "Unable to fetch authors.");
      }
   };

   const editBook = async (formData: FormData) => {
      try {
         if (!activeBook) {
            return false;
         }

         const response = await fetch(`${API_URL}/books/${activeBook.id}`, {
            method: "PUT",
            body: formData,
         });

         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to update book."));
         }

         setBooks(Array.isArray(payload.books) ? payload.books : []);
         showSuccessAlert(String(payload.message || "Book updated successfully!"));
         return true;
      } catch (error) {
         console.error(error);
         showErrorAlert(error, "Unable to update book.");
         return false;
      }
   };

   const addBook = async (formData: FormData) => {
      try {
         const response = await fetch(`${API_URL}/books`, {
            method: "POST",
            body: formData,
         });

         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to create book."));
         }

         setBooks(Array.isArray(payload.books) ? payload.books : []);
         showSuccessAlert(String(payload.message || "Book created successfully!"));
         return true;
      } catch (error) {
         console.error(error);
         showErrorAlert(error, "Unable to create book.");
         return false;
      }
   };

   const bookAddEdit = (formData: FormData) => {
      if (isEdit) {
         return editBook(formData);
      }

      return addBook(formData);
   };

   const bookDelete = async () => {
      try {
         if (!activeBook) {
            return false;
         }

         const response = await fetch(`${API_URL}/books/${activeBook.id}`, {
            method: "DELETE",
         });

         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to delete book."));
         }

         setBooks(Array.isArray(payload.books) ? payload.books : []);
         showSuccessAlert(String(payload.message || "Book deleted successfully!"));
         return true;
      } catch (error) {
         console.error(error);
         showErrorAlert(error, "Unable to delete book.");
         return false;
      }
   };

   const handleBookAdd = () => {
      setActiveBook(undefined);
      setIsEdit(false);
      setIsAddEditModalOpen(true);
   };

   const handleBookEdit = (book: Book) => {
      setActiveBook(book);
      setIsEdit(true);
      setIsAddEditModalOpen(true);
   };

   const handleBookView = (book: Book) => {
      setActiveBook(book);
      setIsViewModalOpen(true);
   };

   const handleBookDelete = (book: Book) => {
      setActiveBook(book);
      setIsDeleteModalOpen(true);
   };

   const renderBookImage = (book: Book) => {
      if (!book.imageUrl) {
         return <span className="text-gray-400">No image</span>;
      }

      return (
         <img
            src={book.imageUrl}
            alt={book.title}
            className="h-16 w-12 rounded border bg-gray-50 object-cover"
         />
      );
   };

   const formatBooksForDisplay = (nextBooks: Book[]) => {
      const nextDataSource: BookTableRow[] = [];

      for (const book of nextBooks) {
         const bookObj = {
            key: book.id,
            id: book.id,
            image: renderBookImage(book),
            title: book.title,
            releaseDate: book.releaseDate,
            description: book.description,
            pages: book.pages,
            author: book.name,
            createdAt: book.createdAt,
            updatedAt: book.updatedAt,
            actions: (
               <div className="flex space-x-4">
                  <Button
                     icon={<IconEdit />}
                     onClick={() => handleBookEdit(book)}
                  />
                  <Button
                     type="primary"
                     icon={<IconView />}
                     onClick={() => handleBookView(book)}
                  />
                  <Button
                     type="primary"
                     icon={<IconDelete />}
                     danger
                     onClick={() => handleBookDelete(book)}
                  />
               </div>
            ),
         };

         nextDataSource.push(bookObj);
      }

      setDataSource(nextDataSource);
   };

   return (
      <div className="h-screen font-mono p-4">
         <header className="relative py-2 border-b">
            <Button size="large" className="rounded-none absolute">
               <Link to="/">⬅️ Dashboard</Link>
            </Button>
            <h1 className="text-center font-bold text-5xl">MANAGE BOOKS</h1>
         </header>
         <main className="py-4 px-4 space-y-6">
            <div className="flex justify-between">
               <Button
                  type="primary"
                  size="large"
                  className="rounded-none"
                  onClick={handleBookAdd}
               >
                  <span className="font-bold">+</span>&nbsp; Add Book
               </Button>
               {isSuccessAlertVisible && (
                  <Alert
                     message={message}
                     type="success"
                     showIcon
                     closable
                  />
               )}
               {isErrorAlertVisible && (
                  <Alert message={message} type="error" showIcon closable />
               )}
            </div>
            <div>
               <Table dataSource={dataSource} columns={columns} size="middle" />
            </div>
         </main>
         <AddEditBookModal
            authors={authors}
            initialValues={activeBook && { ...activeBook, author: activeBook.authorId }}
            isEdit={isEdit}
            isModalOpen={isAddEditModalOpen}
            setIsModalOpen={setIsAddEditModalOpen}
            onOk={bookAddEdit}
         />
         <ViewBookModal
            book={activeBook && { ...activeBook, author: activeBook.name }}
            isModalOpen={isViewModalOpen}
            setIsModalOpen={setIsViewModalOpen}
         />
         <DeleteBookModal
            book={activeBook}
            isModalOpen={isDeleteModalOpen}
            setIsModalOpen={setIsDeleteModalOpen}
            onOk={bookDelete}
         />
      </div>
   );
}

export default BooksPage;
