/**
 * سكريبت تشغيل السيرفر مع ngrok
 * يوفر رابط عام يمكن الدخول منه من أي مكان
 *
 * الاستخدام: node start-public.js
 */

const { spawn } = require('child_process');
const path = require('path');
require('dotenv').config();

const PORT = process.env.PORT || 3000;

// Start the Express server
console.log('🚀 Starting server...\n');
const server = spawn('node', [path.join(__dirname, 'server', 'index.js')], {
    stdio: 'inherit',
    env: { ...process.env }
});

// Wait a moment for server to start, then start ngrok
setTimeout(async () => {
    try {
        const ngrok = require('@ngrok/ngrok');

        const authtoken = process.env.NGROK_AUTHTOKEN;
        if (!authtoken || authtoken.includes('your-')) {
            console.log('\n⚠️  ngrok authtoken not configured!');
            console.log('📌 To get your authtoken:');
            console.log('   1. Go to https://ngrok.com and sign up (free)');
            console.log('   2. Go to Dashboard > Your Authtoken');
            console.log('   3. Copy the authtoken and add it to .env file:');
            console.log('      NGROK_AUTHTOKEN=your-authtoken-here');
            console.log('\n📍 Server is running locally at: http://localhost:' + PORT);
            return;
        }

        console.log('\n🌐 Starting ngrok tunnel...');

        // Set NGROK_DOMAIN in .env to pin a reserved domain.
        // Leave it unset to get a random ngrok URL each run.
        const listener = await ngrok.forward({
            addr: PORT,
            authtoken: authtoken,
            ...(process.env.NGROK_DOMAIN ? { domain: process.env.NGROK_DOMAIN } : {})
        });

        const publicUrl = listener.url();
        console.log('\n' + '='.repeat(60));
        console.log('🌍 PUBLIC URL (share this with anyone):');
        console.log(`\n   ${publicUrl}\n`);
        console.log('='.repeat(60));
        console.log('\nOpen this URL from any device:');
        console.log(`   ${publicUrl}`);
        console.log('\nServer is running. Press Ctrl+C to stop.\n');

    } catch (error) {
        console.error('\n❌ Error starting ngrok:', error.message);
        console.log('\n📍 Server is running locally at: http://localhost:' + PORT);
    }
}, 3000);

// Handle exit
process.on('SIGINT', () => {
    console.log('\n\n🛑 Stopping server...');
    server.kill();
    process.exit();
});

server.on('close', (code) => {
    console.log(`Server exited with code ${code}`);
    process.exit(code);
});
