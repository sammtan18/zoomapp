# Educational JavaScript Download

A small Vite website that provides a button to download a JavaScript file.

## Important

`public/Your_Formal_Invite_pdf.js` is a harmless placeholder, not your previously uploaded script.
Replace it only with JavaScript you have reviewed and confirmed is safe to distribute.

## Run locally

1. Install Node.js.
2. Open a terminal in this project folder.
3. Run `npm install`.
4. Run `npm run dev` to preview the website.
5. Run `npm run build` to create the production site in `dist/`.

## Deploy to Vercel

1. Upload this project to a GitHub repository.
2. Import that repository into Vercel.
3. Keep the framework preset as Vite.
4. Set Build Command to `npm run build`.
5. Set Output Directory to `dist`.
6. Deploy.

The download button points to `/Your_Formal_Invite_pdf.js`.
The Vercel headers configure it as a file attachment, but they cannot suppress
Microsoft Edge SmartScreen or other browser security warnings.
