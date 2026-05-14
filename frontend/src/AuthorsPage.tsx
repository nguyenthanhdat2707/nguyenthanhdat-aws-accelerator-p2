import { Alert, Button, Table } from "antd";
import "./App.css";
import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import { IconEdit } from "./components/IconEdit";
import { IconDelete } from "./components/IconDelete";
import { IconView } from "./components/IconView";
import { Link } from "react-router-dom";
import { Author } from "./models/Author";
import { AddEditAuthorModal } from "./components/AddEditAuthorModal";
import { ViewAuthorModal } from "./components/ViewAuthorModal";
import { DeleteAuthorModal } from "./components/DeleteAuthorModal";
import { API_URL, getErrorMessage, readJson } from "./api";

type AuthorTableRow = Author & {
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
      title: "Image",
      dataIndex: "image",
      key: "image",
   },
   {
      title: "Author",
      dataIndex: "name",
      key: "name",
   },
   {
      title: "Birthday",
      dataIndex: "birthday",
      key: "birthday",
   },
   {
      title: "Description",
      dataIndex: "bio",
      key: "bio",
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

function AuthorsPage() {
   const [authors, setAuthors] = useState<Author[]>([]);
   const [dataSource, setDataSource] = useState<AuthorTableRow[]>([]);
   const [activeAuthor, setActiveAuthor] = useState<Author>();
   const [isAddEditModalOpen, setIsAddEditModalOpen] = useState(false);
   const [isViewModalOpen, setIsViewModalOpen] = useState(false);
   const [isDeleteModalOpen, setIsDeleteModalOpen] = useState(false);
   const [isSuccessAlertVisible, setIsSuccessAlertVisible] = useState(false);
   const [isErrorAlertVisible, setIsErrorAlertVisible] = useState(false);
   const [message, setMessage] = useState("");
   const [isEdit, setIsEdit] = useState(false);

   useEffect(() => {
      void fetchAuthors();
   }, []);

   useEffect(() => {
      formatAuthorsForDisplay(authors);
      // eslint-disable-next-line react-hooks/exhaustive-deps
   }, [authors]);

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

   const editAuthor = async (formData: FormData) => {
      try {
         if (!activeAuthor) {
            return false;
         }

         const response = await fetch(`${API_URL}/authors/${activeAuthor.id}`, {
            method: "PUT",
            body: formData,
         });
         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to update author."));
         }

         setAuthors(Array.isArray(payload.authors) ? payload.authors : []);
         showSuccessAlert(
            String(payload.message || "Author updated successfully!")
         );
         return true;
      } catch (error) {
         console.error(error);
         showErrorAlert(error, "Unable to update author.");
         return false;
      }
   };

   const addAuthor = async (formData: FormData) => {
      try {
         const response = await fetch(`${API_URL}/authors`, {
            method: "POST",
            body: formData,
         });
         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to create author."));
         }

         setAuthors(Array.isArray(payload.authors) ? payload.authors : []);
         showSuccessAlert(
            String(payload.message || "Author created successfully!")
         );
         return true;
      } catch (error) {
         console.error(error);
         showErrorAlert(error, "Unable to create author.");
         return false;
      }
   };

   const authorAddEdit = (formData: FormData) => {
      if (isEdit) {
         return editAuthor(formData);
      }

      return addAuthor(formData);
   };

   const authorDelete = async () => {
      try {
         if (!activeAuthor) {
            return false;
         }

         const response = await fetch(`${API_URL}/authors/${activeAuthor.id}`, {
            method: "DELETE",
         });
         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to delete author."));
         }

         setAuthors(Array.isArray(payload.authors) ? payload.authors : []);
         showSuccessAlert(
            String(payload.message || "Author deleted successfully!")
         );
         return true;
      } catch (error) {
         console.error(error);
         showErrorAlert(error, "Unable to delete author.");
         return false;
      }
   };

   const handleAuthorAdd = () => {
      setActiveAuthor(undefined);
      setIsEdit(false);
      setIsAddEditModalOpen(true);
   };

   const handleAuthorEdit = (author: Author) => {
      setActiveAuthor(author);
      setIsEdit(true);
      setIsAddEditModalOpen(true);
   };

   const handleAuthorView = (author: Author) => {
      setActiveAuthor(author);
      setIsViewModalOpen(true);
   };

   const handleAuthorDelete = (author: Author) => {
      setActiveAuthor(author);
      setIsDeleteModalOpen(true);
   };

   const renderAuthorImage = (author: Author) => {
      if (!author.imageUrl) {
         return <span className="text-gray-400">No image</span>;
      }

      return (
         <img
            src={author.imageUrl}
            alt={author.name}
            className="h-14 w-14 rounded border bg-gray-50 object-cover"
         />
      );
   };

   const formatAuthorsForDisplay = (nextAuthors: Author[]) => {
      const nextDataSource: AuthorTableRow[] = [];

      for (const author of nextAuthors) {
         const authorObj = {
            key: author.id,
            id: author.id,
            image: renderAuthorImage(author),
            name: author.name,
            birthday: author.birthday,
            bio: author.bio,
            createdAt: author.createdAt,
            updatedAt: author.updatedAt,
            actions: (
               <div className="flex space-x-4">
                  <Button
                     icon={<IconEdit />}
                     onClick={() => handleAuthorEdit(author)}
                  />
                  <Button
                     type="primary"
                     icon={<IconView />}
                     onClick={() => handleAuthorView(author)}
                  />
                  <Button
                     type="primary"
                     icon={<IconDelete />}
                     danger
                     onClick={() => handleAuthorDelete(author)}
                  />
               </div>
            ),
         };

         nextDataSource.push(authorObj);
      }

      setDataSource(nextDataSource);
   };

   return (
      <div className="h-screen font-mono p-4">
         <header className="relative py-2 border-b">
            <Button size="large" className="rounded-none absolute">
               <Link to="/">⬅️ Dashboard</Link>
            </Button>
            <h1 className="text-center font-bold text-5xl">MANAGE AUTHORS</h1>
         </header>
         <main className="py-4 px-4 space-y-6">
            <div className="flex justify-between">
               <Button
                  type="primary"
                  size="large"
                  className="rounded-none"
                  onClick={handleAuthorAdd}
               >
                  <span className="font-bold">+</span>&nbsp; Add Author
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
         <AddEditAuthorModal
            initialValues={activeAuthor}
            isEdit={isEdit}
            isModalOpen={isAddEditModalOpen}
            setIsModalOpen={setIsAddEditModalOpen}
            onOk={authorAddEdit}
         />
         <ViewAuthorModal
            author={activeAuthor}
            isModalOpen={isViewModalOpen}
            setIsModalOpen={setIsViewModalOpen}
         />
         <DeleteAuthorModal
            author={activeAuthor}
            isModalOpen={isDeleteModalOpen}
            setIsModalOpen={setIsDeleteModalOpen}
            onOk={authorDelete}
         />
      </div>
   );
}

export default AuthorsPage;
