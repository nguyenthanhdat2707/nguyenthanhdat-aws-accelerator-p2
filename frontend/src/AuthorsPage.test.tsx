import { render, screen } from "@testing-library/react";
import type { ReactNode } from "react";
import { MemoryRouter } from "react-router-dom";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import AuthorsPage from "./AuthorsPage";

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

vi.mock("./components/AddEditAuthorModal", () => ({
  AddEditAuthorModal: () => null,
}));

vi.mock("./components/ViewAuthorModal", () => ({
  ViewAuthorModal: () => null,
}));

vi.mock("./components/DeleteAuthorModal", () => ({
  DeleteAuthorModal: () => null,
}));

const authors = [
  {
    id: 3,
    name: "Jane Austen",
    birthday: "1775-12-16",
    bio: "English novelist",
    imageUrl: "https://signed.example/authors/jane.png",
    imageKey: "authors/jane.png",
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

describe("AuthorsPage", () => {
  beforeEach(() => {
    vi.spyOn(console, "log").mockImplementation(() => {});
    vi.spyOn(console, "error").mockImplementation(() => {});
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
  });

  it("loads authors through the nginx proxy path", async () => {
    const fetchMock = vi.fn((input: string | URL | Request) => {
      const url = String(input);

      if (url.endsWith("/api/authors")) {
        return Promise.resolve(json({ authors }));
      }

      return Promise.reject(new Error(`Unexpected fetch URL: ${url}`));
    });

    vi.stubGlobal("fetch", fetchMock);

    render(
      <MemoryRouter>
        <AuthorsPage />
      </MemoryRouter>
    );

    expect(await screen.findByText("Jane Austen")).toBeInTheDocument();
    expect(await screen.findByAltText("Jane Austen")).toHaveAttribute(
      "src",
      "https://signed.example/authors/jane.png"
    );
    expect(fetchMock).toHaveBeenCalledWith("/api/authors");
  });
});
