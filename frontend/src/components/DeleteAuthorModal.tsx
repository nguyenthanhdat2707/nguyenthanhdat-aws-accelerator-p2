import { Modal } from "antd";
import { useState } from "react";
import { Author } from "../models/Author";

type Props = {
   isModalOpen: boolean;
   author?: Author;
   setIsModalOpen: React.Dispatch<React.SetStateAction<boolean>>;
   onOk: () => Promise<boolean>;
};

export const DeleteAuthorModal = ({
   isModalOpen,
   author,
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
         title="Delete Author"
         open={isModalOpen}
         onOk={handleOk}
         confirmLoading={confirmLoading}
         okType="danger"
         okText="Delete"
         onCancel={handleCancel}
      >
         <p>
            Are you sure, you want to delete author{" "}
            <span className="font-bold">{` ${author?.name}`}</span>?
         </p>
      </Modal>
   );
};
