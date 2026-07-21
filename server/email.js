require('dotenv').config();

let nodemailer;
let transporter;

try {
    nodemailer = require('nodemailer');

    // Create transporter
    transporter = nodemailer.createTransport({
        service: 'gmail',
        auth: {
            user: process.env.EMAIL_USER,
            pass: process.env.EMAIL_PASS
        }
    });
} catch (error) {
    console.log('⚠️  Nodemailer not installed. Email features will be disabled.');
    console.log('   To enable email: npm install nodemailer');
}

// Email templates
const getVerificationEmailTemplate = (code, lang = 'ar') => {
    if (lang === 'ar') {
        return {
            subject: 'رمز التحقق من حسابك',
            html: `
                <!DOCTYPE html>
                <html dir="rtl" lang="ar">
                <head>
                    <meta charset="UTF-8">
                    <style>
                        body {
                            font-family: 'Arial', sans-serif;
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            padding: 40px 20px;
                            margin: 0;
                        }
                        .container {
                            max-width: 600px;
                            margin: 0 auto;
                            background: white;
                            border-radius: 20px;
                            padding: 40px;
                            box-shadow: 0 10px 40px rgba(0, 0, 0, 0.2);
                        }
                        h1 {
                            color: #667eea;
                            text-align: center;
                            margin-bottom: 20px;
                        }
                        .code-box {
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            color: white;
                            font-size: 36px;
                            font-weight: bold;
                            text-align: center;
                            padding: 30px;
                            border-radius: 15px;
                            margin: 30px 0;
                            letter-spacing: 10px;
                        }
                        p {
                            color: #555;
                            line-height: 1.8;
                            font-size: 16px;
                            text-align: center;
                        }
                        .footer {
                            text-align: center;
                            margin-top: 30px;
                            padding-top: 20px;
                            border-top: 1px solid #eee;
                            color: #999;
                            font-size: 14px;
                        }
                    </style>
                </head>
                <body>
                    <div class="container">
                        <h1>🔐 رمز التحقق</h1>
                        <p>مرحباً!</p>
                        <p>شكراً لتسجيلك في موقعنا. استخدم الرمز التالي لتأكيد حسابك:</p>
                        <div class="code-box">${code}</div>
                        <p>هذا الرمز صالح لمدة 10 دقائق فقط.</p>
                        <p>إذا لم تطلب هذا الرمز، يرجى تجاهل هذا البريد.</p>
                        <div class="footer">
                            <p>تم الإرسال من موقع المصادقة</p>
                            <p>Authentication Website © 2026</p>
                        </div>
                    </div>
                </body>
                </html>
            `
        };
    } else {
        return {
            subject: 'Your Verification Code',
            html: `
                <!DOCTYPE html>
                <html lang="en">
                <head>
                    <meta charset="UTF-8">
                    <style>
                        body {
                            font-family: 'Arial', sans-serif;
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            padding: 40px 20px;
                            margin: 0;
                        }
                        .container {
                            max-width: 600px;
                            margin: 0 auto;
                            background: white;
                            border-radius: 20px;
                            padding: 40px;
                            box-shadow: 0 10px 40px rgba(0, 0, 0, 0.2);
                        }
                        h1 {
                            color: #667eea;
                            text-align: center;
                            margin-bottom: 20px;
                        }
                        .code-box {
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            color: white;
                            font-size: 36px;
                            font-weight: bold;
                            text-align: center;
                            padding: 30px;
                            border-radius: 15px;
                            margin: 30px 0;
                            letter-spacing: 10px;
                        }
                        p {
                            color: #555;
                            line-height: 1.8;
                            font-size: 16px;
                            text-align: center;
                        }
                        .footer {
                            text-align: center;
                            margin-top: 30px;
                            padding-top: 20px;
                            border-top: 1px solid #eee;
                            color: #999;
                            font-size: 14px;
                        }
                    </style>
                </head>
                <body>
                    <div class="container">
                        <h1>🔐 Verification Code</h1>
                        <p>Hello!</p>
                        <p>Thank you for signing up. Use the following code to verify your account:</p>
                        <div class="code-box">${code}</div>
                        <p>This code is valid for 10 minutes only.</p>
                        <p>If you didn't request this code, please ignore this email.</p>
                        <div class="footer">
                            <p>Sent from Authentication Website</p>
                            <p>Authentication Website © 2026</p>
                        </div>
                    </div>
                </body>
                </html>
            `
        };
    }
};

const getPasswordResetTemplate = (code, lang = 'ar') => {
    if (lang === 'ar') {
        return {
            subject: 'إعادة تعيين كلمة المرور',
            html: `
                <!DOCTYPE html>
                <html dir="rtl" lang="ar">
                <head>
                    <meta charset="UTF-8">
                    <style>
                        body {
                            font-family: 'Arial', sans-serif;
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            padding: 40px 20px;
                            margin: 0;
                        }
                        .container {
                            max-width: 600px;
                            margin: 0 auto;
                            background: white;
                            border-radius: 20px;
                            padding: 40px;
                            box-shadow: 0 10px 40px rgba(0, 0, 0, 0.2);
                        }
                        h1 {
                            color: #667eea;
                            text-align: center;
                            margin-bottom: 20px;
                        }
                        .code-box {
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            color: white;
                            font-size: 36px;
                            font-weight: bold;
                            text-align: center;
                            padding: 30px;
                            border-radius: 15px;
                            margin: 30px 0;
                            letter-spacing: 10px;
                        }
                        p {
                            color: #555;
                            line-height: 1.8;
                            font-size: 16px;
                            text-align: center;
                        }
                        .footer {
                            text-align: center;
                            margin-top: 30px;
                            padding-top: 20px;
                            border-top: 1px solid #eee;
                            color: #999;
                            font-size: 14px;
                        }
                    </style>
                </head>
                <body>
                    <div class="container">
                        <h1>🔑 إعادة تعيين كلمة المرور</h1>
                        <p>مرحباً!</p>
                        <p>تلقينا طلباً لإعادة تعيين كلمة المرور الخاصة بك. استخدم الرمز التالي:</p>
                        <div class="code-box">${code}</div>
                        <p>هذا الرمز صالح لمدة 10 دقائق فقط.</p>
                        <p>إذا لم تطلب إعادة تعيين كلمة المرور، يرجى تجاهل هذا البريد وحسابك آمن.</p>
                        <div class="footer">
                            <p>تم الإرسال من موقع المصادقة</p>
                            <p>Authentication Website © 2026</p>
                        </div>
                    </div>
                </body>
                </html>
            `
        };
    } else {
        return {
            subject: 'Password Reset Request',
            html: `
                <!DOCTYPE html>
                <html lang="en">
                <head>
                    <meta charset="UTF-8">
                    <style>
                        body {
                            font-family: 'Arial', sans-serif;
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            padding: 40px 20px;
                            margin: 0;
                        }
                        .container {
                            max-width: 600px;
                            margin: 0 auto;
                            background: white;
                            border-radius: 20px;
                            padding: 40px;
                            box-shadow: 0 10px 40px rgba(0, 0, 0, 0.2);
                        }
                        h1 {
                            color: #667eea;
                            text-align: center;
                            margin-bottom: 20px;
                        }
                        .code-box {
                            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
                            color: white;
                            font-size: 36px;
                            font-weight: bold;
                            text-align: center;
                            padding: 30px;
                            border-radius: 15px;
                            margin: 30px 0;
                            letter-spacing: 10px;
                        }
                        p {
                            color: #555;
                            line-height: 1.8;
                            font-size: 16px;
                            text-align: center;
                        }
                        .footer {
                            text-align: center;
                            margin-top: 30px;
                            padding-top: 20px;
                            border-top: 1px solid #eee;
                            color: #999;
                            font-size: 14px;
                        }
                    </style>
                </head>
                <body>
                    <div class="container">
                        <h1>🔑 Password Reset</h1>
                        <p>Hello!</p>
                        <p>We received a request to reset your password. Use the following code:</p>
                        <div class="code-box">${code}</div>
                        <p>This code is valid for 10 minutes only.</p>
                        <p>If you didn't request a password reset, please ignore this email. Your account is safe.</p>
                        <div class="footer">
                            <p>Sent from Authentication Website</p>
                            <p>Authentication Website © 2026</p>
                        </div>
                    </div>
                </body>
                </html>
            `
        };
    }
};

// Send verification email
async function sendVerificationEmail(to, code, lang = 'ar') {
    if (!transporter) {
        console.log(`⚠️  Email not configured. Verification code for ${to}: ${code}`);
        return { success: false, error: 'Email service not configured', code };
    }

    const template = getVerificationEmailTemplate(code, lang);

    const mailOptions = {
        from: `"موقع المصادقة" <${process.env.EMAIL_USER}>`,
        to,
        subject: template.subject,
        html: template.html
    };

    try {
        const info = await transporter.sendMail(mailOptions);
        console.log('✅ Email sent:', info.messageId);
        return { success: true, messageId: info.messageId };
    } catch (error) {
        console.error('❌ Error sending email:', error.message);
        console.log(`📧 Verification code for ${to}: ${code}`);
        return { success: false, error: error.message, code };
    }
}

// Send password reset email
async function sendPasswordResetEmail(to, code, lang = 'ar') {
    if (!transporter) {
        console.log(`⚠️  Email not configured. Reset code for ${to}: ${code}`);
        return { success: false, error: 'Email service not configured', code };
    }

    const template = getPasswordResetTemplate(code, lang);

    const mailOptions = {
        from: `"موقع المصادقة" <${process.env.EMAIL_USER}>`,
        to,
        subject: template.subject,
        html: template.html
    };

    try {
        const info = await transporter.sendMail(mailOptions);
        console.log('✅ Email sent:', info.messageId);
        return { success: true, messageId: info.messageId };
    } catch (error) {
        console.error('❌ Error sending email:', error.message);
        console.log(`📧 Reset code for ${to}: ${code}`);
        return { success: false, error: error.message, code };
    }
}

module.exports = {
    sendVerificationEmail,
    sendPasswordResetEmail
};
