const admin = require('firebase-admin');
const serviceAccount = require('./service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function makeAdmin() {
  const users = await db.collection('users').get();
  if (users.empty) {
    console.log('No users found');
    process.exit(0);
  }
  const firstUser = users.docs[0];
  await db.collection('users').doc(firstUser.id).update({
    role: 'admin',
  });
  console.log('✅ Made admin:', firstUser.data().email);
  process.exit(0);
}

makeAdmin().catch(console.error);
