import { Form, FormInstance, Input, Upload } from "antd";
import { useEffect } from "react";
import { Author } from "../models/Author";

interface Props {
   initialValues?: Author;
   onFormInstanceReady: (instance: FormInstance<Author>) => void;
}

const { TextArea } = Input;

const normalizeUploadValue = (event: { fileList?: unknown[] } | unknown[]) => {
   if (Array.isArray(event)) {
      return event;
   }

   return event?.fileList || [];
};

export const AuthorCreateEditForm = ({
   initialValues,
   onFormInstanceReady,
}: Props) => {
   const [form] = Form.useForm();

   useEffect(() => {
      onFormInstanceReady(form);
   }, [form, onFormInstanceReady]);

   return (
      <Form
         form={form}
         layout="vertical"
         name="add_edit_author_form"
         initialValues={initialValues}
      >
         <Form.Item
            name="name"
            label="Name"
            rules={[{ required: true, message: "Please enter an author name" }]}
         >
            <Input type="text" placeholder="Name" />
         </Form.Item>
         <Form.Item
            name="birthday"
            label="Birthday"
            rules={[{ required: true, message: "Please select a birthday" }]}
         >
            <Input type="date" />
         </Form.Item>
         <Form.Item
            name="bio"
            label="Description"
            rules={[{ required: true, message: "Please enter a description" }]}
         >
            <TextArea rows={4} placeholder="Description" />
         </Form.Item>
         <Form.Item
            name="image"
            label="Image"
            valuePropName="fileList"
            getValueFromEvent={normalizeUploadValue}
         >
            <Upload
               listType="picture-card"
               maxCount={1}
               accept="image/*"
               beforeUpload={() => false}
            >
               <div>
                  <div style={{ marginTop: 8 }}>Upload</div>
               </div>
            </Upload>
         </Form.Item>
      </Form>
   );
};
