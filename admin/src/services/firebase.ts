import { initializeApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getFunctions } from 'firebase/functions';

// Web configuration for Firebase project xperiencefxapp (non-secret public client config).
const firebaseConfig = {
  apiKey: 'AIzaSyB-p5RA0bqpEfa-FsG46myqwzJbqbT1-Fc',
  authDomain: 'xperiencefxapp.firebaseapp.com',
  projectId: 'xperiencefxapp',
  storageBucket: 'xperiencefxapp.firebasestorage.app',
  messagingSenderId: '822099537021',
  appId: '1:822099537021:android:8f3778d7ca131200815514',
};

export const firebaseApp = initializeApp(firebaseConfig);
export const auth = getAuth(firebaseApp);
export const functions = getFunctions(firebaseApp, 'us-central1');
