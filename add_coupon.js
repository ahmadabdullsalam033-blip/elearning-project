const admin = require('firebase-admin');
const serviceAccount = require('./service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function addCoupon() {
  await db.collection('coupons').add({
    code: 'SHKAR20',
    description: '20% off any course',
    discountType: 'percentage',
    discountValue: 20,
    maxUses: 100,
    usedCount: 0,
    isActive: true,
    expiresAt: null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  await db.collection('coupons').add({
    code: 'SAVE10',
    description: '\$10 off any course',
    discountType: 'fixed',
    discountValue: 10,
    maxUses: 50,
    usedCount: 0,
    isActive: true,
    expiresAt: null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log('✅ Sample coupons added!');
  process.exit(0);
}

addCoupon().catch(console.error);
