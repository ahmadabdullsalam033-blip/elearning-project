const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");

admin.initializeApp();

// Email transporter - using Gmail
const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: "ahmadabdullsalam033@gmail.com", // Replace with your Gmail
    pass: "ygkj ylor ieui ivyp",    // Replace with Gmail App Password
  },
});

// Send email when user enrolls
exports.sendEnrollmentEmail = functions.firestore
    .document("enrollments/{userId}/courses/{courseId}")
    .onCreate(async (snap, context) => {
      try {
        const {userId, courseId} = context.params;

        // Get user data
        const userDoc = await admin.firestore()
            .collection("users")
            .doc(userId)
            .get();
        const user = userDoc.data();
        if (!user?.email) return null;

        // Get course data
        const courseDoc = await admin.firestore()
            .collection("courses")
            .doc(courseId)
            .get();
        const course = courseDoc.data();

        // Send email
        await transporter.sendMail({
          from: '"Shkar Academy" <ahmadabdullsalam033@gmail.com>',
          to: user.email,
          subject: `🎉 Enrolled in ${course?.title_en}!`,
          html: `
            <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
              <div style="background: linear-gradient(135deg, #6C63FF, #4B44CC); padding: 40px; text-align: center; border-radius: 12px 12px 0 0;">
                <h1 style="color: white; margin: 0; font-size: 32px;">S</h1>
                <h2 style="color: white; margin: 10px 0 0;">Shkar Academy</h2>
              </div>
              <div style="background: #f9f9f9; padding: 40px; border-radius: 0 0 12px 12px;">
                <h2 style="color: #333;">Congratulations! 🎉</h2>
                <p style="color: #666; font-size: 16px;">
                  Hi <strong>${user.name || user.email}</strong>,
                </p>
                <p style="color: #666; font-size: 16px;">
                  You have successfully enrolled in:
                </p>
                <div style="background: white; border-left: 4px solid #6C63FF; padding: 20px; margin: 20px 0; border-radius: 8px;">
                  <h3 style="color: #6C63FF; margin: 0;">${course?.title_en}</h3>
                  <p style="color: #666; margin: 8px 0 0;">${course?.description_en || ''}</p>
                </div>
                <a href="https://shkar-35e4e.web.app" 
                   style="display: inline-block; background: #6C63FF; color: white; padding: 14px 32px; border-radius: 8px; text-decoration: none; font-weight: bold; margin-top: 16px;">
                  Start Learning Now →
                </a>
                <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
                <p style="color: #999; font-size: 12px; text-align: center;">
                  © 2024 Shkar Academy. All rights reserved.
                </p>
              </div>
            </div>
          `,
        });

        console.log("Enrollment email sent to:", user.email);
        return null;
      } catch (error) {
        console.error("Error sending enrollment email:", error);
        return null;
      }
    });

// Send welcome email when user registers
exports.sendWelcomeEmail = functions.firestore
    .document("users/{userId}")
    .onCreate(async (snap, context) => {
      try {
        const user = snap.data();
        if (!user?.email) return null;

        await transporter.sendMail({
          from: '"Shkar Academy" <ahmadabdullsalam033@gmail.com>',
          to: user.email,
          subject: "Welcome to Shkar Academy! 🚀",
          html: `
            <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
              <div style="background: linear-gradient(135deg, #6C63FF, #4B44CC); padding: 40px; text-align: center; border-radius: 12px 12px 0 0;">
                <h1 style="color: white; margin: 0; font-size: 32px;">S</h1>
                <h2 style="color: white; margin: 10px 0 0;">Shkar Academy</h2>
              </div>
              <div style="background: #f9f9f9; padding: 40px; border-radius: 0 0 12px 12px;">
                <h2 style="color: #333;">Welcome aboard! 🎓</h2>
                <p style="color: #666; font-size: 16px;">
                  Hi <strong>${user.name || user.email}</strong>,
                </p>
                <p style="color: #666; font-size: 16px;">
                  Welcome to Shkar Academy! We are excited to have you join our learning community.
                </p>
                <div style="background: white; padding: 20px; border-radius: 8px; margin: 20px 0;">
                  <h3 style="color: #333; margin: 0 0 16px;">Get started by:</h3>
                  <ul style="color: #666; padding-left: 20px; line-height: 2;">
                    <li>Browsing our course catalog</li>
                    <li>Enrolling in your first course</li>
                    <li>Completing lessons to earn certificates</li>
                  </ul>
                </div>
                <a href="https://shkar-35e4e.web.app" 
                   style="display: inline-block; background: #6C63FF; color: white; padding: 14px 32px; border-radius: 8px; text-decoration: none; font-weight: bold;">
                  Explore Courses →
                </a>
                <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
                <p style="color: #999; font-size: 12px; text-align: center;">
                  © 2024 Shkar Academy. All rights reserved.
                </p>
              </div>
            </div>
          `,
        });

        console.log("Welcome email sent to:", user.email);
        return null;
      } catch (error) {
        console.error("Error sending welcome email:", error);
        return null;
      }
    });

// Send certificate email
exports.sendCertificateEmail = functions.firestore
    .document("certificates/{certId}")
    .onCreate(async (snap, context) => {
      try {
        const cert = snap.data();
        if (!cert?.userId) return null;

        const userDoc = await admin.firestore()
            .collection("users")
            .doc(cert.userId)
            .get();
        const user = userDoc.data();
        if (!user?.email) return null;

        await transporter.sendMail({
          from: '"Shkar Academy" <ahmadabdullsalam033@gmail.com>',
          to: user.email,
          subject: `🏆 Certificate Earned - ${cert.courseTitle}`,
          html: `
            <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
              <div style="background: linear-gradient(135deg, #6C63FF, #4B44CC); padding: 40px; text-align: center; border-radius: 12px 12px 0 0;">
                <h1 style="color: white; margin: 0; font-size: 32px;">🏆</h1>
                <h2 style="color: white; margin: 10px 0 0;">Certificate Earned!</h2>
              </div>
              <div style="background: #f9f9f9; padding: 40px; border-radius: 0 0 12px 12px;">
                <h2 style="color: #333;">Congratulations! 🎉</h2>
                <p style="color: #666; font-size: 16px;">
                  Hi <strong>${user.name || user.email}</strong>,
                </p>
                <p style="color: #666; font-size: 16px;">
                  You have successfully completed:
                </p>
                <div style="background: white; border: 2px solid #6C63FF; padding: 24px; margin: 20px 0; border-radius: 12px; text-align: center;">
                  <p style="color: #999; margin: 0; font-size: 12px; letter-spacing: 2px;">CERTIFICATE OF COMPLETION</p>
                  <h3 style="color: #6C63FF; margin: 12px 0; font-size: 22px;">${cert.courseTitle}</h3>
                  <p style="color: #999; margin: 0; font-size: 12px;">Issued by Shkar Academy</p>
                </div>
                <a href="https://shkar-35e4e.web.app/certificate/${cert.courseId}" 
                   style="display: inline-block; background: #6C63FF; color: white; padding: 14px 32px; border-radius: 8px; text-decoration: none; font-weight: bold;">
                  View Certificate →
                </a>
                <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
                <p style="color: #999; font-size: 12px; text-align: center;">
                  © 2024 Shkar Academy. All rights reserved.
                </p>
              </div>
            </div>
          `,
        });

        console.log("Certificate email sent to:", user.email);
        return null;
      } catch (error) {
        console.error("Error sending certificate email:", error);
        return null;
      }
    });

// Manual email trigger from admin
exports.sendManualEmail = functions.https.onCall(
    async (data, context) => {
      try {
        const {to, subject, message} = data;

        await transporter.sendMail({
          from: '"Shkar Academy" <ahmadabdullsalam033@gmail.com>',
          to,
          subject,
          html: `
            <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
              <div style="background: linear-gradient(135deg, #6C63FF, #4B44CC); padding: 40px; text-align: center; border-radius: 12px 12px 0 0;">
                <h2 style="color: white; margin: 0;">Shkar Academy</h2>
              </div>
              <div style="background: #f9f9f9; padding: 40px; border-radius: 0 0 12px 12px;">
                <p style="color: #666; font-size: 16px; line-height: 1.6;">${message}</p>
                <hr style="border: none; border-top: 1px solid #eee; margin: 30px 0;">
                <p style="color: #999; font-size: 12px; text-align: center;">
                  © 2024 Shkar Academy. All rights reserved.
                </p>
              </div>
            </div>
          `,
        });

        return {success: true};
      } catch (error) {
        throw new functions.https.HttpsError(
            "internal", error.message);
      }
    });
