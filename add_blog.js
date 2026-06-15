const admin = require('firebase-admin');
const serviceAccount = require('./service-account.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function addBlogPosts() {
  const posts = [
    {
      title_ku: 'بەخێربێیت بۆ ئەکادیمیای شێکار',
      title_en: 'Welcome to Sheekar Academy',
      title_ar: 'مرحباً بك في أكاديمية شيكار',
      excerpt_ku: 'ئەکادیمیای شێکار یەکەمین پلاتفۆرمی فێربوونی کوردی یە کە هەزاران کۆرس و وانە پێشکەش دەکات.',
      excerpt_en: 'Sheekar Academy is the first Kurdish learning platform offering thousands of courses.',
      content_ku: 'ئەکادیمیای شێکار یەکەمین پلاتفۆرمی فێربوونی کوردی یە. ئێمە باوەڕمان وایە کە فێربوون مافی هەموو کەسێکە. لەم پلاتفۆرمەدا دەتوانی هەزاران کۆرس و وانە بیخوێنیتەوە بە کوردی، عەرەبی و ئینگلیزی.\n\nکۆرسەکانمان لە بوارە جیاوازەکانداکان دەگرێتەوە وەک:\n• ئەندازیاری نەرمەواڵە\n• دیزاین و ئارتی\n• بازرگانی و ئابووری\n• زمان و وێژە\n• بەرزەکانی بیرکاری\n\nئێستا تۆمار بکە و فێربوونت دەستبکە!',
      content_en: 'Sheekar Academy is the first Kurdish learning platform. We believe education is a right for everyone. On this platform you can learn thousands of courses in Kurdish, Arabic and English.\n\nOur courses cover various fields including software engineering, design, business, languages, and more.\n\nSign up now and start learning!',
      category: 'هەواڵ',
      readTime: '3',
      author: 'Sheekar Academy',
      views: 0,
      likes: 0,
      isPublished: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    {
      title_ku: '٥ شوێن بۆ فێربوونی بەرنامەسازی',
      title_en: '5 Tips for Learning Programming',
      title_ar: '5 نصائح لتعلم البرمجة',
      excerpt_ku: 'بەرنامەسازی فێربوون ئیرادە و راهێنانی هەمیشەیی دەوێت. ئەمانە ٥ شوێنە باشەکانی فێربوون.',
      excerpt_en: 'Learning programming requires dedication and consistent practice. Here are 5 best tips.',
      content_ku: '١. هەموو ڕۆژێک کۆدی بنووسە\nیەکەم و گرنگترین ئامۆژگاری ئەوەیە کە هەموو ڕۆژ کۆد بنووسی. حەتا ئەگەر ١٥ خولەک بێت.\n\n٢. لە پڕۆژەی ڕاستەقینە کار بکە\nتەنها خوێندنەوەی تیۆری بەس نییە. دەبێت پڕۆژەی ڕاستەقینە بساتە کار.\n\n٣. خەتاکانت بناسە\nخەتا بەشێکی گرنگی فێربوونە. لە خەتاکانت فێر بە.\n\n٤. بەشداری کۆمیونیتی بکە\nپرسیاری لە کۆمیونیتیەکان بکە و زانیاریت هاوبەش بکە.\n\n٥. ئەگەری ویست هەبێت\nباوەڕ بە خۆت هەبێ. هەموو پڕۆگرامەر لە سفر دەستیپێکردووە.',
      content_en: '1. Code every day\nThe most important tip is to code every day, even if just 15 minutes.\n\n2. Work on real projects\nReading theory alone is not enough. You need to build real projects.\n\n3. Learn from your mistakes\nMistakes are an important part of learning. Learn from them.\n\n4. Join communities\nAsk questions in communities and share your knowledge.\n\n5. Stay motivated\nBelieve in yourself. Every programmer started from scratch.',
      category: 'ئامۆژگاری',
      readTime: '5',
      author: 'Sheekar Academy',
      views: 0,
      likes: 0,
      isPublished: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    {
      title_ku: 'کۆرسی فلاتەر: فێربوونی داهاتوو',
      title_en: 'Flutter Course: The Future of Learning',
      title_ar: 'دورة Flutter: مستقبل التعلم',
      excerpt_ku: 'فلاتەر تەکنەلۆژیایەکی گرنگە بۆ دروستکردنی ئەپی مۆبایل. فێربووی لەشێکاردا.',
      excerpt_en: 'Flutter is an important technology for building mobile apps. Learn it at Sheekar.',
      content_ku: 'فلاتەر فریمەوەرکێکی گوگڵە کە دەتوانیت پێیەوە ئەپی iOS، Android و وێب دروست بکەیت بەکاربردنی کۆدێکی یەکە.\n\nلە کۆرسی شێکاردا، یاد دەگیری:\n• دامەزراندنی فلاتەر\n• زمانی دارت\n• دروستکردنی UI\n• هاوکارکردن لەگەڵ Firebase\n• بڵاوکردنەوەی ئەپ\n\nئێستا تۆمار بکە!',
      content_en: 'Flutter is Google\'s framework that lets you build iOS, Android and Web apps using a single codebase.\n\nIn Sheekar\'s course, you will learn:\n• Installing Flutter\n• Dart language\n• Building UI\n• Integrating with Firebase\n• Publishing your app\n\nSign up now!',
      category: 'نوێکاری',
      readTime: '4',
      author: 'Sheekar Academy',
      views: 0,
      likes: 0,
      isPublished: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    },
  ];

  for (const post of posts) {
    await db.collection('blog').add(post);
    console.log('✅ Added post:', post.title_ku);
  }

  console.log('✅ All blog posts added!');
  process.exit(0);
}

addBlogPosts().catch(console.error);
