const admin = require('firebase-admin');
const serviceAccount = require('./service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

const courses = [
  {
    title_en: 'Flutter Development Masterclass',
    title_ar: 'دورة تطوير Flutter الشاملة',
    description_en: 'Learn Flutter from scratch and build beautiful cross-platform apps.',
    description_ar: 'تعلم Flutter من الصفر وابنِ تطبيقات جميلة متعددة المنصات.',
    thumbnail: '',
    price: 0,
    rating: 4.8,
    totalStudents: 1234,
    category: 'Programming',
    instructor: 'Ahmed Ali',
    totalLessons: 24,
    totalHours: 10,
    isFeatured: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  },
  {
    title_en: 'UI/UX Design Fundamentals',
    title_ar: 'أساسيات تصميم واجهة المستخدم',
    description_en: 'Master the art of designing beautiful user interfaces.',
    description_ar: 'أتقن فن تصميم واجهات المستخدم الجميلة.',
    thumbnail: '',
    price: 29,
    rating: 4.9,
    totalStudents: 856,
    category: 'Design',
    instructor: 'Sara Ahmed',
    totalLessons: 18,
    totalHours: 8,
    isFeatured: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  },
  {
    title_en: 'Python for Beginners',
    title_ar: 'بايثون للمبتدئين',
    description_en: 'Start your programming journey with Python.',
    description_ar: 'ابدأ رحلتك البرمجية مع بايثون.',
    thumbnail: '',
    price: 0,
    rating: 4.7,
    totalStudents: 2341,
    category: 'Programming',
    instructor: 'Omar Hassan',
    totalLessons: 20,
    totalHours: 9,
    isFeatured: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  },
  {
    title_en: 'Arabic Language Course',
    title_ar: 'دورة اللغة العربية',
    description_en: 'Learn Arabic language from basics to advanced.',
    description_ar: 'تعلم اللغة العربية من الأساسيات إلى المتقدم.',
    thumbnail: '',
    price: 19,
    rating: 4.6,
    totalStudents: 543,
    category: 'Language',
    instructor: 'Fatima Mohammed',
    totalLessons: 30,
    totalHours: 15,
    isFeatured: true,
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  },
  {
    title_en: 'Digital Marketing',
    title_ar: 'التسويق الرقمي',
    description_en: 'Master digital marketing strategies for business growth.',
    description_ar: 'أتقن استراتيجيات التسويق الرقمي لنمو الأعمال.',
    thumbnail: '',
    price: 39,
    rating: 4.5,
    totalStudents: 987,
    category: 'Business',
    instructor: 'Khalid Ibrahim',
    totalLessons: 22,
    totalHours: 12,
    isFeatured: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  },
];

async function addCourses() {
  for (const course of courses) {
    const ref = await db.collection('courses').add(course);
    console.log('Added course:', course.title_en, 'ID:', ref.id);

    // Add sample lessons for each course
    const lessons = [
      { title_en: 'Introduction', title_ar: 'مقدمة', order: 1, duration: 10, isFree: true, videoUrl: '' },
      { title_en: 'Getting Started', title_ar: 'البدء', order: 2, duration: 15, isFree: true, videoUrl: '' },
      { title_en: 'Core Concepts', title_ar: 'المفاهيم الأساسية', order: 3, duration: 20, isFree: false, videoUrl: '' },
      { title_en: 'Advanced Topics', title_ar: 'مواضيع متقدمة', order: 4, duration: 25, isFree: false, videoUrl: '' },
      { title_en: 'Final Project', title_ar: 'المشروع النهائي', order: 5, duration: 30, isFree: false, videoUrl: '' },
    ];

    for (const lesson of lessons) {
      await db.collection('courses').doc(ref.id).collection('lessons').add(lesson);
    }
    console.log('Added lessons for:', course.title_en);
  }
  console.log('✅ All courses and lessons added successfully!');
  process.exit(0);
}

addCourses().catch(console.error);
// Kurdish course titles can be added in Firestore directly
console.log('Add Kurdish title_ku field to your courses in Firestore!');
