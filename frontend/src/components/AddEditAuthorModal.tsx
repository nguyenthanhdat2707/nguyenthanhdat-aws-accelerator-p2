import { Modal } from "antd";
import { FormInstance } from "antd/es/form/Form";
import { useState } from "react";
import { AuthorCreateEditForm } from "./AuthorCreateEditForm";
import { Author } from "../models/Author";

type Props = {
   isModalOpen: boolean;
   isEdit: boolean;
   initialValues?: Author;
   setIsModalOpen: React.Dispatch<React.SetStateAction<boolean>>;
   onOk: (values: FormData) => Promise<boolean>;
};

export const AddEditAuthorModal = ({
   isModalOpen,
   isEdit,
   initialValues,
   setIsModalOpen,
   onOk,
}: Props) => {
   const [formInstance, setFormInstance] = useState<FormInstance>();
   const [confirmLoading, setConfirmLoading] = useState(false);

   const handleOk = async () => {
      try {
         if (!formInstance) {
            return;
         }

         const values = await formInstance.validateFields();
         const formData = new FormData();

         Object.keys(values).forEach((key) => {
            if (
               key === "image" &&
               Array.isArray(values[key]) &&
               values[key].length > 0
            ) {
               const file = values[key][0]?.originFileObj;

               if (file) {
                  formData.append("image", file);
               }
            } else if (key !== "image") {
               formData.append(key, values[key]);
            }
         });

         setConfirmLoading(true);
         const isSuccess = await onOk(formData);

         if (isSuccess) {
            formInstance.resetFields();
            setIsModalOpen(false);
         }
      } catch (error) {
         console.log("Failed:", error);
      } finally {
         setConfirmLoading(false);
      }
   };

   const handleCancel = () => {
      setIsModalOpen(false);
   };

   return (
      <Modal
         title={isEdit ? "Edit Author" : "Add Author"}
         open={isModalOpen}
         okText={isEdit ? "Save" : "Add"}
         onOk={handleOk}
         confirmLoading={confirmLoading}
         okButtonProps={{ autoFocus: true }}
         onCancel={handleCancel}
         width={750}
         destroyOnClose
      >
         <AuthorCreateEditForm
            initialValues={initialValues}
            onFormInstanceReady={(instance: FormInstance) => {
               setFormInstance(instance);
            }}
         />
      </Modal>
   );
};
