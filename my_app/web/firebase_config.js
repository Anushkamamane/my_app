// Firebase configuration
const firebaseConfig = {
  apiKey: "AIzaSyAEDFvjbMFqc83gZ-4qnWdsZ9yAA_62EgY",
  authDomain: "myapp-2c11b.firebaseapp.com",
  projectId: "myapp-2c11b",
  storageBucket: "myapp-2c11b.firebasestorage.app",
  messagingSenderId: "540123851142",
  appId: "1:540123851142:web:4624929ab51b5a8dab6407",
  measurementId: "G-RREFHJDVHD"
};

// Initialize Firebase
import { initializeApp } from "https://www.gstatic.com/firebasejs/12.12.1/firebase-app.js";
import { getAuth } from "https://www.gstatic.com/firebasejs/12.12.1/firebase-auth.js";
import { getFirestore } from "https://www.gstatic.com/firebasejs/12.12.1/firebase-firestore.js";
import { getAnalytics } from "https://www.gstatic.com/firebasejs/12.12.1/firebase-analytics.js";

const app = initializeApp(firebaseConfig);
const auth = getAuth(app);
const db = getFirestore(app);
const analytics = getAnalytics(app);

window.firebase = { app, auth, db, analytics };