import { Form, FormInstance, Input, Select, Upload } from "antd";
import { useEffect } from "react";
import { BookFormDTO } from "../models/Books";
import { Author } from "../models/Author";

interface Props {
   initialValues?: BookFormDTO;
   authors: Author[];
   onFormInstanceReady: (instance: FormInstance<BookFormDTO>) => void;
}

const { TextArea } = Input;

const normalizeUploadValue = (event: { fileList?: unknown[] } | unknown[]) => {
   if (Array.isArray(event)) {
      return event;
   }

   return event?.fileList || [];
};

export const BookCreateEditForm = ({
   initialValues,
   authors,
   onFormInstanceReady,
}: Props) => {
   const [form] = Form.useForm();

   useEffect(() => {
      onFormInstanceReady(form);
   }, [form, onFormInstanceReady]);

   const renderOptions = () => {
      return authors.map((author) => ({ value: author.id, label: author.name }));
   };

   return (
      <Form
         form={form}
         layout="vertical"
         name="add_edit_book_form"
         initialValues={initialValues}
      >
         <Form.Item
            name="title"
            label="Title"
            rules={[{ required: true, message: "Please enter a title" }]}
         >
            <Input type="text" placeholder="Title" />
         </Form.Item>
         <Form.Item
            name="releaseDate"
            label="Release Date"
            rules={[{ required: true, message: "Please select a release date" }]}
         >
            <Input type="date" />
         </Form.Item>
         <Form.Item
            name="description"
            label="Description"
            rules={[{ required: true, message: "Please enter a description" }]}
         >
            <TextArea rows={4} placeholder="Description" />
         </Form.Item>
         <Form.Item
            name="pages"
            label="Pages"
            rules={[
               { required: true, message: "Please enter total pages" },
               {
                  validator: (_, value) => {
                     const pages = Number(value);

                     if (Number.isInteger(pages) && pages > 0) {
                        return Promise.resolve();
                     }

                     return Promise.reject(
                        new Error("Pages must be a positive integer")
                     );
                  },
               },
            ]}
         >
            <Input type="number" placeholder="Pages" />
         </Form.Item>
         <Form.Item
            name="author"
            label="Author"
            rules={[{ required: true, message: "Please select an author" }]}
         >
            <Select placeholder="Author" options={renderOptions()} />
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
