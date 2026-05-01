import { Modal } from "antd";
import { useState } from "react";
import { Book } from "../models/Books";

type Props = {
   isModalOpen: boolean;
   book?: Book;
   setIsModalOpen: React.Dispatch<React.SetStateAction<boolean>>;
   onOk: () => Promise<boolean>;
};

export const DeleteBookModal = ({
   isModalOpen,
   book,
   setIsModalOpen,
   onOk,
}: Props) => {
   const [confirmLoading, setConfirmLoading] = useState(false);

   const handleOk = async () => {
      setConfirmLoading(true);

      try {
         const isSuccess = await onOk();

         if (isSuccess) {
            setIsModalOpen(false);
         }
      } finally {
         setConfirmLoading(false);
      }
   };

   const handleCancel = () => {
      setIsModalOpen(false);
   };

   return (
      <Modal
         title="Delete Book"
         open={isModalOpen}
         onOk={handleOk}
         confirmLoading={confirmLoading}
         okType="danger"
         okText="Delete"
         onCancel={handleCancel}
      >
         <p>
            Are you sure, you want to delete book{" "}
            <span className="font-bold">{` ${book?.title}`}</span>?
         </p>
      </Modal>
   );
};
