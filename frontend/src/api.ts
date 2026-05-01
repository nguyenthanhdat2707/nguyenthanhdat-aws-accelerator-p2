export const API_URL = (import.meta.env.VITE_API_URL || "/api").replace(
   /\/+$/,
   ""
);

export const readJson = async (response: Response) => {
   try {
      return await response.json();
   } catch {
      return {};
   }
};

export const getErrorMessage = (
   error: unknown,
   fallback = "Something went wrong."
) => {
   if (error instanceof Error && error.message) {
      return error.message;
   }

   return fallback;
};
