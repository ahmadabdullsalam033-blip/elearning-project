const admin = require('firebase-admin');
const serviceAccount = require('./service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function makeInstructor() {
  // Get all users
  const users = await db.collection('users').get();
  
  if (users.empty) {
    console.log('No users found. Please register first in the app.');
    process.exit(0);
  }

  // Make first user an instructor
  const firstUser = users.docs[0];
  await db.collection('users').doc(firstUser.id).update({
    role: 'instructor',
    instructorBio: 'Expert instructor at Shkar',
    instructorTitle: 'Senior Developer',
  });

  console.log('✅ Made user instructor:', firstUser.data().email);
  process.exit(0);
}

makeInstructor().catch(console.error);
