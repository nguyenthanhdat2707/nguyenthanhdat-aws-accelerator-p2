import { Modal } from "antd";
import { Author } from "../models/Author";

type Props = {
   isModalOpen: boolean;
   author?: Author;
   setIsModalOpen: React.Dispatch<React.SetStateAction<boolean>>;
};

export const ViewAuthorModal = ({
   isModalOpen,
   author,
   setIsModalOpen,
}: Props) => {
   const handleCancel = () => {
      setIsModalOpen(false);
   };

   const renderAuthorDetails = () => {
      if (!author) {
         return null;
      }

      const details = [
         { label: "ID", value: author.id },
         { label: "NAME", value: author.name },
         { label: "BIRTHDAY", value: author.birthday },
         { label: "DESCRIPTION", value: author.bio },
         { label: "CREATED DATE", value: author.createdAt },
         { label: "UPDATED DATE", value: author.updatedAt },
      ];

      return (
         <>
            {author.imageUrl && (
               <div>
                  <p className="font-bold">AUTHOR IMAGE</p>
                  <img
                     src={author.imageUrl}
                     alt={author.name}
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
         title="Author Details"
         open={isModalOpen}
         okButtonProps={{
            hidden: true,
         }}
         onCancel={handleCancel}
         cancelText="Close"
         width={1000}
      >
         <div className="space-y-3">{renderAuthorDetails()}</div>
      </Modal>
   );
};
