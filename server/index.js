const express = require('express');
const path = require('path');
const cookieParser = require('cookie-parser');
require('dotenv').config();

const authRoutes = require('./routes/auth');
const clientsRoutes = require('./routes/clients');
const placesRoutes = require('./routes/places');
const productsRoutes = require('./routes/products');
const categoriesRoutes = require('./routes/categories');
const ordersRoutes = require('./routes/orders');

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(express.json({ limit: '5mb' }));
app.use(express.urlencoded({ limit: '5mb', extended: true }));
app.use(cookieParser());

// Serve static files
app.use(express.static(path.join(__dirname, '../public')));

// Serve uploaded images
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Routes
app.use('/api', authRoutes);
app.use('/api/clients', clientsRoutes);
app.use('/api/places', placesRoutes);
app.use('/api/products', productsRoutes);
app.use('/api/categories', categoriesRoutes);
app.use('/api/orders', ordersRoutes);

// Serve HTML pages
app.get('/login', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/login.html'));
});

app.get('/signup', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/signup.html'));
});

app.get('/forgot-password', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/forgot-password.html'));
});

app.get('/verify-email', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/verify-email.html'));
});

app.get('/profile', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/profile.html'));
});

app.get('/add-client', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/add-client.html'));
});

app.get('/edit-client/:id', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/edit-client.html'));
});

app.get('/add-place', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/add-place.html'));
});

app.get('/edit-place/:id', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/edit-place.html'));
});

app.get('/add-product', (req, res) => {
    res.redirect('/products');
});

app.get('/clients', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/clients.html'));
});

app.get('/places', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/places.html'));
});

app.get('/products', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/products.html'));
});

app.get('/orders', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/orders.html'));
});

// App update endpoint - serves version info
app.get('/api/app-version', (req, res) => {
    const fs = require('fs');
    const versionFile = path.join(__dirname, 'app-version.json');
    if (fs.existsSync(versionFile)) {
        const data = JSON.parse(fs.readFileSync(versionFile, 'utf8'));
        res.json(data);
    } else {
        res.json({ version: '1.0.0', build: 1, forceUpdate: false });
    }
});

// Serve APK download
app.use('/api/download-apk', express.static(path.join(__dirname, 'app-releases')));

// Flow Dash - App update endpoint
app.get('/api/flow-dash-version', (req, res) => {
    const fs = require('fs');
    const versionFile = path.join(__dirname, 'flow-dash-version.json');
    if (fs.existsSync(versionFile)) {
        const data = JSON.parse(fs.readFileSync(versionFile, 'utf8'));
        res.json(data);
    } else {
        res.json({ version: '1.0.0', build: 1, forceUpdate: false, changelog: '' });
    }
});

// Flow Dash - Serve APK download
app.use('/api/download-flow-dash', express.static(path.join(__dirname, 'flow-dash-releases')));

// Lu Flow Privacy Policy
app.get('/lu-flow/privacy', (req, res) => {
    res.send(`<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Lu Flow - Privacy Policy</title>
<style>
body { font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif; max-width: 800px; margin: 40px auto; padding: 20px; line-height: 1.6; color: #333; }
h1 { color: #00BFFF; border-bottom: 3px solid #00BFFF; padding-bottom: 10px; }
h2 { color: #5E60CE; margin-top: 30px; }
h3 { color: #7400B8; }
.contact { background: #f0f8ff; padding: 15px; border-radius: 8px; margin: 20px 0; }
.warning { background: #fff3cd; padding: 12px; border-left: 4px solid #ffc107; border-radius: 4px; }
.last-updated { color: #888; font-style: italic; }
</style>
</head>
<body>
<h1>💧 Lu Flow - Privacy Policy</h1>
<p class="last-updated">Last Updated: May 6, 2026</p>

<h2>Introduction</h2>
<p>Welcome to <strong>Lu Flow</strong>! This Privacy Policy explains how we handle information when you use our game.</p>
<div class="contact">
<strong>Developer:</strong> Girgis Adel<br>
<strong>Contact:</strong> gogy.bairy@gmail.com
</div>

<h2>Information We Collect</h2>
<p>Lu Flow is designed to respect your privacy. We collect minimal information:</p>

<h3>1. Game Progress (Stored Locally)</h3>
<p>Your level progress, stars, coins, achievements, settings, profile name and avatar are stored <strong>only on your device</strong>.</p>

<h3>2. Advertising (Google AdMob)</h3>
<p>We use Google AdMob. AdMob may collect Advertising ID, IP address, device info, and app usage data for ads.</p>
<p>Governed by: <a href="https://policies.google.com/privacy">Google Privacy Policy</a></p>
<p>Opt out: Settings &gt; Google &gt; Ads &gt; Opt out of Ads Personalization</p>

<h3>3. App Updates</h3>
<p>The app checks for updates via our server. Only app version is sent. No personal data.</p>

<h2>Children's Privacy</h2>
<p>Lu Flow is suitable for ages 4+. The "Kids Mode" is designed safe and educational. We do not knowingly collect personal information from children.</p>

<h2>Data Sharing</h2>
<p>We do <strong>NOT</strong> sell your data, share for marketing, or track across other apps.</p>
<p>We <strong>DO</strong> use Google AdMob for advertising.</p>

<h2>Your Rights</h2>
<ul>
<li>Delete all data by uninstalling the app</li>
<li>Opt out of ad personalization in Android settings</li>
<li>Contact us with any questions</li>
</ul>

<h2>Changes</h2>
<p>We may update this policy. Changes will be posted here.</p>

<h2>Contact</h2>
<div class="contact">
<strong>Email:</strong> gogy.bairy@gmail.com
</div>

<hr>
<p style="text-align: center; color: #888;">By using Lu Flow, you agree to this Privacy Policy.</p>
</body>
</html>`);
});

// Arrow Escape - App update endpoint
app.get('/api/arrow-app-version', (req, res) => {
    const fs = require('fs');
    const versionFile = path.join(__dirname, 'arrow-app-version.json');
    if (fs.existsSync(versionFile)) {
        const data = JSON.parse(fs.readFileSync(versionFile, 'utf8'));
        res.json(data);
    } else {
        res.json({ version: '1.0.0', build: 1, forceUpdate: false });
    }
});

// Arrow Escape - Serve APK download
app.use('/api/download-arrow-apk', express.static(path.join(__dirname, 'arrow-releases')));

// Default route
app.get('/', (req, res) => {
    res.redirect('/login');
});

// Dashboard route
app.get('/dashboard', (req, res) => {
    res.sendFile(path.join(__dirname, '../views/dashboard.html'));
});

// Start server
app.listen(PORT, () => {
    console.log('\n🚀 Server is running!');
    console.log(`📍 URL: http://localhost:${PORT}`);
    console.log('\n📄 Available pages:');
    console.log(`   - Login: http://localhost:${PORT}/login`);
    console.log(`   - Signup: http://localhost:${PORT}/signup`);
    console.log(`   - Forgot Password: http://localhost:${PORT}/forgot-password`);
    console.log(`   - Dashboard: http://localhost:${PORT}/dashboard`);
    console.log(`   - Profile: http://localhost:${PORT}/profile`);
    console.log('\n✅ Ready to accept requests!\n');
});
