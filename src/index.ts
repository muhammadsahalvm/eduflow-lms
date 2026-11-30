import express from "express";
// The Vercel build compiles the backend first, so import the compiled output.
import { createApp } from "../backend/dist/app.js";

// Vercel's Express detector requires a direct `express` import here.
void express;

// Vercel maps all requests to this root-level Express app. Local development
// and `npm start` continue to use backend/src/index.ts.
const app = createApp();

export default app;
