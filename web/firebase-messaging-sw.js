importScripts("https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js");

firebase.initializeApp({
  apiKey: "AIzaSyBbTJvX-HntPAmf6xmqVL8Si6NmPrdPeUc",
  authDomain: "shkar-35e4e.firebaseapp.com",
  projectId: "shkar-35e4e",
  storageBucket: "shkar-35e4e.firebasestorage.app",
  messagingSenderId: "786895137312",
  appId: "1:786895137312:web:2b1fed74597f9c30b4ea45",
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log("Background message:", payload);
  const { title, body } = payload.notification;
  self.registration.showNotification(title, {
    body,
    icon: "/icons/Icon-192.png",
  });
});
