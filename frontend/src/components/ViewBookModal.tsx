import { Modal } from "antd";
import { Book } from "../models/Books";

type Props = {
   isModalOpen: boolean;
   book?: Book & { author?: string };
   setIsModalOpen: React.Dispatch<React.SetStateAction<boolean>>;
};

export const ViewBookModal = ({ isModalOpen, book, setIsModalOpen }: Props) => {
   const handleCancel = () => {
      setIsModalOpen(false);
   };

   const renderBookDetails = () => {
      if (!book) {
         return null;
      }

      const details = [
         { label: "ID", value: book.id },
         { label: "TITLE", value: book.title },
         { label: "RELEASE DATE", value: book.releaseDate },
         { label: "BOOK DESCRIPTION", value: book.description },
         { label: "TOTAL PAGES", value: book.pages },
         { label: "AUTHOR", value: book.author || book.name },
         { label: "CREATED DATE", value: book.createdAt },
         { label: "UPDATED DATE", value: book.updatedAt },
      ];

      return (
         <>
            {book.imageUrl && (
               <div>
                  <p className="font-bold">BOOK COVER</p>
                  <img
                     src={book.imageUrl}
                     alt={book.title}
                     className="max-h-64 rounded border object-contain"
                  />
               </div>
            )}
            {details.map((detail) => (
               <div key={detail.label}>
                  <p className="font-bold">{detail.label}</p>
                  <p>{detail.value}</p>
               </div>
            ))}
         </>
      );
   };

   return (
      <Modal
         title="Book Details"
         open={isModalOpen}
         okButtonProps={{
            hidden: true,
         }}
         onCancel={handleCancel}
         cancelText="Close"
         width={1000}
      >
         <div className="space-y-3">{renderBookDetails()}</div>
      </Modal>
   );
};
