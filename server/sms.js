require('dotenv').config();

let twilioClient;

try {
    const twilio = require('twilio');

    const accountSid = process.env.TWILIO_ACCOUNT_SID;
    const authToken = process.env.TWILIO_AUTH_TOKEN;

    if (accountSid && authToken && !accountSid.includes('your-')) {
        twilioClient = twilio(accountSid, authToken);
        console.log('✅ Twilio SMS service ready');
    } else {
        console.log('⚠️  Twilio not configured. SMS features will be disabled.');
    }
} catch (error) {
    console.log('⚠️  Twilio not installed. SMS features will be disabled.');
}

// Send verification SMS
async function sendVerificationSMS(phoneNumber, code) {
    if (!twilioClient) {
        console.log(`⚠️  SMS not configured. Verification code for ${phoneNumber}: ${code}`);
        return { success: false, error: 'SMS service not configured', code };
    }

    // Format phone number for Egypt (add +2 if needed)
    let formattedNumber = phoneNumber;
    if (phoneNumber.startsWith('01')) {
        formattedNumber = '+2' + phoneNumber;
    } else if (phoneNumber.startsWith('1') && phoneNumber.length === 10) {
        formattedNumber = '+20' + phoneNumber;
    } else if (!phoneNumber.startsWith('+')) {
        formattedNumber = '+' + phoneNumber;
    }

    try {
        const message = await twilioClient.messages.create({
            body: `رمز التحقق الخاص بك هو: ${code}\nهذا الرمز صالح لمدة 10 دقائق.\n\nYour verification code is: ${code}\nThis code is valid for 10 minutes.`,
            from: process.env.TWILIO_PHONE_NUMBER,
            to: formattedNumber
        });

        console.log(`✅ SMS sent to ${formattedNumber}: ${message.sid}`);
        return { success: true, messageSid: message.sid };
    } catch (error) {
        console.error(`❌ Error sending SMS to ${formattedNumber}:`, error.message);
        console.log(`📱 Verification code for ${phoneNumber}: ${code}`);
        return { success: false, error: error.message, code };
    }
}

// Send password reset SMS
async function sendPasswordResetSMS(phoneNumber, code) {
    if (!twilioClient) {
        console.log(`⚠️  SMS not configured. Reset code for ${phoneNumber}: ${code}`);
        return { success: false, error: 'SMS service not configured', code };
    }

    // Format phone number for Egypt
    let formattedNumber = phoneNumber;
    if (phoneNumber.startsWith('01')) {
        formattedNumber = '+2' + phoneNumber;
    } else if (phoneNumber.startsWith('1') && phoneNumber.length === 10) {
        formattedNumber = '+20' + phoneNumber;
    } else if (!phoneNumber.startsWith('+')) {
        formattedNumber = '+' + phoneNumber;
    }

    try {
        const message = await twilioClient.messages.create({
            body: `رمز إعادة تعيين كلمة المرور: ${code}\nهذا الرمز صالح لمدة 10 دقائق.\n\nPassword reset code: ${code}\nThis code is valid for 10 minutes.`,
            from: process.env.TWILIO_PHONE_NUMBER,
            to: formattedNumber
        });

        console.log(`✅ Reset SMS sent to ${formattedNumber}: ${message.sid}`);
        return { success: true, messageSid: message.sid };
    } catch (error) {
        console.error(`❌ Error sending reset SMS to ${formattedNumber}:`, error.message);
        console.log(`📱 Reset code for ${phoneNumber}: ${code}`);
        return { success: false, error: error.message, code };
    }
}

module.exports = {
    sendVerificationSMS,
    sendPasswordResetSMS
};
