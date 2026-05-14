import { render, screen } from "@testing-library/react";
import type { ReactNode } from "react";
import { MemoryRouter } from "react-router-dom";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import BooksPage from "./BooksPage";

vi.mock("antd", () => ({
  Alert: ({ message }: { message: string }) => <div>{message}</div>,
  Button: ({
    children,
    onClick,
  }: {
    children: ReactNode;
    onClick?: () => void;
  }) => <button onClick={onClick}>{children}</button>,
  Table: ({
    dataSource = [],
    columns = [],
  }: {
    dataSource?: Array<Record<string, unknown>>;
    columns?: Array<{ key?: string; dataIndex?: string }>;
  }) => (
    <table>
      <tbody>
        {dataSource.map((row, rowIndex) => (
          <tr key={String(row.key ?? row.id ?? rowIndex)}>
            {columns.map((column) => (
              <td key={column.key ?? column.dataIndex}>
                {row[column.dataIndex ?? ""] as ReactNode}
              </td>
            ))}
          </tr>
        ))}
      </tbody>
    </table>
  ),
}));

vi.mock("./components/AddEditBookModal", () => ({
  AddEditBookModal: () => null,
}));

vi.mock("./components/ViewBookModal", () => ({
  ViewBookModal: () => null,
}));

vi.mock("./components/DeleteBookModal", () => ({
  DeleteBookModal: () => null,
}));

const books = [
  {
    id: 4,
    title: "Pride and Prejudice",
    releaseDate: "1813-01-28",
    description: "Novel of manners",
    pages: 224,
    imageUrl: "https://signed.example/books/pride.png",
    imageKey: "books/pride.png",
    createdAt: "2024-05-29",
    updatedAt: "2024-05-29",
    authorId: 3,
    name: "Jane Austen",
    birthday: "1775-12-16",
    bio: "Author",
    authorImageUrl: null,
    authorImageKey: null,
  },
];

const authors = [
  {
    id: 3,
    name: "Jane Austen",
    birthday: "1775-12-16",
    bio: "Author",
    imageUrl: null,
    imageKey: null,
    createdAt: "2024-05-29",
    updatedAt: "2024-05-29",
  },
];

const json = (payload: unknown, status = 200) =>
  new Response(JSON.stringify(payload), {
    status,
    headers: {
      "Content-Type": "application/json",
    },
  });

describe("BooksPage", () => {
  beforeEach(() => {
    vi.spyOn(console, "log").mockImplementation(() => {});
    vi.spyOn(console, "error").mockImplementation(() => {});
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
  });

  it("loads books and authors through the nginx proxy path", async () => {
    const fetchMock = vi.fn((input: string | URL | Request) => {
      const url = String(input);

      if (url.endsWith("/api/books")) {
        return Promise.resolve(json({ books }));
      }

      if (url.endsWith("/api/authors")) {
        return Promise.resolve(json({ authors }));
      }

      return Promise.reject(new Error(`Unexpected fetch URL: ${url}`));
    });

    vi.stubGlobal("fetch", fetchMock);

    render(
      <MemoryRouter>
        <BooksPage />
      </MemoryRouter>
    );

    expect(await screen.findByText("Pride and Prejudice")).toBeInTheDocument();
    expect(await screen.findByText("Jane Austen")).toBeInTheDocument();
    expect(
      await screen.findByAltText("Pride and Prejudice")
    ).toHaveAttribute("src", "https://signed.example/books/pride.png");

    expect(fetchMock.mock.calls.map(([url]) => String(url)).sort()).toEqual([
      "/api/authors",
      "/api/books",
    ]);
  });

  it("shows the backend message when the books endpoint fails", async () => {
    const fetchMock = vi.fn((input: string | URL | Request) => {
      const url = String(input);

      if (url.endsWith("/api/books")) {
        return Promise.resolve(
          json({ message: "Books API unavailable" }, 503)
        );
      }

      if (url.endsWith("/api/authors")) {
        return Promise.resolve(json({ authors }));
      }

      return Promise.reject(new Error(`Unexpected fetch URL: ${url}`));
    });

    vi.stubGlobal("fetch", fetchMock);

    render(
      <MemoryRouter>
        <BooksPage />
      </MemoryRouter>
    );

    expect(await screen.findByText("Books API unavailable")).toBeInTheDocument();
  });
});
