/* eslint-disable @typescript-eslint/no-explicit-any */
import { Button } from "antd";
import "./App.css";
import { Link } from "react-router-dom";
import {
   Chart as ChartJS,
   CategoryScale,
   LinearScale,
   BarElement,
   Title,
   Tooltip,
   Legend,
   ChartData,
   ArcElement,
} from "chart.js";
import { Bar, Pie } from "react-chartjs-2";
import { useEffect, useState } from "react";
import { Book } from "./models/Books";
import { API_URL, readJson } from "./api";

ChartJS.register(
   ArcElement,
   CategoryScale,
   LinearScale,
   BarElement,
   Title,
   Tooltip,
   Legend
);

const barChartOptions = {
   responsive: true,
   plugins: {
      legend: {
         position: "top" as const,
      },
      title: {
         display: true,
         text: "Book Length Distribution",
      },
   },
   scales: {
      y: {
         min: 150,
         max: 700,
         ticks: {
            stepSize: 10,
         },
      },
   },
};

function App() {
   const [books, setBooks] = useState<Book[]>([]);
   const [booksBarChartData, setBooksBarChartData] =
      useState<ChartData<"bar">>();
   const [pieChartData, setPieChartData] = useState<ChartData<"pie">>();

   useEffect(() => {
      void fetchBooks();
   }, []);

   useEffect(() => {
      if (books.length === 0) {
         setBooksBarChartData(undefined);
         return;
      }

      const labels = books.map((book) => book.title);
      const data = books.map((book) => book.pages);

      setBooksBarChartData({
         labels,
         datasets: [
            {
               label: "Total Pages",
               data,
               backgroundColor: generateColors(data.length),
               borderColor: generateColors(data.length),
               borderWidth: 1,
            },
         ],
      });
   }, [books]);

   useEffect(() => {
      if (books.length === 0) {
         setPieChartData(undefined);
         return;
      }

      const authorBookCount = new Map<string, number>();

      for (const book of books) {
         const authorName = book.name;

         if (authorBookCount.has(authorName)) {
            authorBookCount.set(
               authorName,
               authorBookCount.get(authorName)! + 1
            );
         } else {
            authorBookCount.set(authorName, 1);
         }
      }

      const chartData = {
         labels: Array.from(authorBookCount.keys()),
         datasets: [
            {
               label: "Book Count",
               data: Array.from(authorBookCount.values()),
               backgroundColor: generateColors(authorBookCount.size),
               borderColor: generateColors(authorBookCount.size),
               borderWidth: 1,
            },
         ],
      };

      setPieChartData(chartData);
   }, [books]);

   function generateColors(numColors: number) {
      const colors: string[] = [];
      const colorPalette = ["#ff6384", "#38aecc", "#ffd700", "#4caf50", "#9c27b0"];

      for (let i = 0; i < numColors; i++) {
         colors.push(colorPalette[i % colorPalette.length]);
      }

      return colors;
   }

   const fetchBooks = async () => {
      try {
         const response = await fetch(`${API_URL}/books`);
         const payload = await readJson(response);

         if (!response.ok) {
            throw new Error(String(payload.message || "Unable to fetch books."));
         }

         setBooks(Array.isArray(payload.books) ? payload.books : []);
      } catch (error) {
         console.log(error);
         setBooks([]);
      }
   };

   return (
      <div className="h-screen font-mono p-4">
         <header className="py-2 border-b">
            <h1 className="text-center font-bold text-5xl">Dashboard</h1>
         </header>
         <main className="py-4 px-4 space-y-6">
            <div className="space-x-4">
               <Button type="primary" size="large" className="rounded-none">
                  <Link to="books">Books</Link>
               </Button>
               <Button type="primary" size="large" className="rounded-none">
                  <Link to="authors">Authors</Link>
               </Button>
            </div>
            <div className="p-12 flex justify-between" style={{ height: "100%" }}>
               <div>{pieChartData && <Pie width={500} data={pieChartData} />}</div>
               <div>
                  {booksBarChartData && (
                     <Bar
                        style={{
                           display: "block",
                           boxSizing: "border-box",
                           height: "500px",
                           width: "900px",
                        }}
                        width={1800}
                        height={900}
                        options={barChartOptions}
                        data={booksBarChartData}
                     />
                  )}
               </div>
            </div>
         </main>
      </div>
   );
}

export default App;
