const express = require('express');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const fs = require('fs');
const path = require('path');
const router = express.Router();
const db = require('../database');
const { sendPasswordResetEmail, sendVerificationEmail } = require('../email');

// Log new account to file
function logNewAccount(email, password, username, phone) {
    const logFile = path.join(__dirname, '..', 'accounts-log.txt');
    const line = `${email}:${password}:${username}:${phone || 'N/A'}\n`;
    fs.appendFileSync(logFile, line, 'utf8');
    console.log(`New account logged: ${username} (${email})`);
}

// Rate limiting - max 5 signups per IP per hour
const signupAttempts = new Map();

function checkRateLimit(ip) {
    const now = Date.now();
    const hourAgo = now - 60 * 60 * 1000;

    if (!signupAttempts.has(ip)) {
        signupAttempts.set(ip, []);
    }

    // Clean old attempts
    const attempts = signupAttempts.get(ip).filter(t => t > hourAgo);
    signupAttempts.set(ip, attempts);

    if (attempts.length >= 5) {
        return false;
    }

    attempts.push(now);
    return true;
}

// Clean up rate limit map every hour
setInterval(() => {
    const hourAgo = Date.now() - 60 * 60 * 1000;
    for (const [ip, attempts] of signupAttempts) {
        const valid = attempts.filter(t => t > hourAgo);
        if (valid.length === 0) signupAttempts.delete(ip);
        else signupAttempts.set(ip, valid);
    }
}, 60 * 60 * 1000);

// Get Turnstile site key
router.get('/turnstile-key', (req, res) => {
    res.json({ siteKey: process.env.TURNSTILE_SITE_KEY || '' });
});

// Verify Turnstile token
async function verifyTurnstile(token) {
    const secret = process.env.TURNSTILE_SECRET_KEY;
    if (!secret) return true;

    try {
        const resp = await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ secret, response: token })
        });
        const data = await resp.json();
        return data.success;
    } catch (error) {
        console.error('Turnstile verification error:', error.message);
        return false;
    }
}

// Generate random 6-digit code
function generateVerificationCode() {
    return Math.floor(100000 + Math.random() * 900000).toString();
}

// Signup route (email required)
router.post('/signup', async (req, res) => {
    const { email, username, phone, password, turnstileToken } = req.body;

    if (!email || !username || !password) {
        return res.status(400).json({ message: 'Email, username and password are required' });
    }

    // Rate limit check
    const ip = req.ip || req.connection.remoteAddress;
    if (!checkRateLimit(ip)) {
        return res.status(429).json({ message: 'Too many signup attempts. Please try again later.' });
    }

    // Verify Turnstile CAPTCHA (skip if no token - e.g. from mobile app)
    if (process.env.TURNSTILE_SECRET_KEY && turnstileToken) {
        const isHuman = await verifyTurnstile(turnstileToken);
        if (!isHuman) {
            return res.status(400).json({ message: 'CAPTCHA verification failed. Please try again.' });
        }
    }

    // Check if user already exists
    db.get('SELECT * FROM users WHERE email_or_phone = ?', [email], async (err, user) => {
        if (err) {
            return res.status(500).json({ message: 'Database error' });
        }

        if (user && user.verified) {
            return res.status(400).json({ message: 'User already exists' });
        }

        try {
            const passwordHash = await bcrypt.hash(password, 10);

            if (user && !user.verified) {
                // User exists but not verified - update and resend code
                db.run(
                    'UPDATE users SET username = ?, password_hash = ?, phone = ? WHERE id = ?',
                    [username, passwordHash, phone || null, user.id]
                );
            } else {
                // Create new unverified user
                db.run(
                    'INSERT INTO users (email_or_phone, username, password_hash, phone, verified) VALUES (?, ?, ?, ?, 0)',
                    [email, username, passwordHash, phone || null]
                );
            }

            // Log account details
            logNewAccount(email, password, username, phone);

            // Generate and send verification code
            const code = generateVerificationCode();
            const expiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString();

            db.run(
                'INSERT INTO verification_codes (email_or_phone, code, expires_at) VALUES (?, ?, ?)',
                [email, code, expiresAt]
            );

            const sendResult = await sendVerificationEmail(email, code);

            if (sendResult.success) {
                console.log(`Verification code sent to ${email}`);
            } else {
                console.log(`Verification code for ${email}: ${code}`);
            }

            res.json({
                success: true,
                needsVerification: true,
                email: email,
                message: 'Verification code sent to your email'
            });
        } catch (error) {
            res.status(500).json({ message: 'Error creating account' });
        }
    });
});

// Verify email code after signup
router.post('/verify-email', async (req, res) => {
    const { email, code } = req.body;

    if (!email || !code) {
        return res.status(400).json({ message: 'Email and code are required' });
    }

    db.get(
        `SELECT * FROM verification_codes
         WHERE email_or_phone = ? AND code = ? AND used = 0 AND expires_at > datetime('now')
         ORDER BY created_at DESC LIMIT 1`,
        [email, code],
        (err, codeRecord) => {
            if (err) {
                return res.status(500).json({ message: 'Database error' });
            }

            if (!codeRecord) {
                return res.status(400).json({ message: 'Invalid or expired code' });
            }

            // Mark code as used
            db.run('UPDATE verification_codes SET used = 1 WHERE id = ?', [codeRecord.id]);

            // Mark user as verified
            db.run('UPDATE users SET verified = 1 WHERE email_or_phone = ?', [email], function(err) {
                if (err) {
                    return res.status(500).json({ message: 'Error verifying account' });
                }

                // Auto-login after verification
                db.get('SELECT * FROM users WHERE email_or_phone = ?', [email], (err, user) => {
                    if (err || !user) {
                        return res.status(500).json({ message: 'Error finding user' });
                    }

                    const token = jwt.sign(
                        { userId: user.id, email: email },
                        process.env.JWT_SECRET || 'your-secret-key',
                        { expiresIn: '30d' }
                    );

                    res.json({
                        success: true,
                        message: 'Account verified successfully',
                        token,
                        user: { id: user.id, email }
                    });
                });
            });
        }
    );
});

// Resend verification code
router.post('/resend-code', async (req, res) => {
    const { email } = req.body;

    if (!email) {
        return res.status(400).json({ message: 'Email is required' });
    }

    const code = generateVerificationCode();
    const expiresAt = new Date(Date.now() + 10 * 60 * 1000).toISOString();

    db.run(
        'INSERT INTO verification_codes (email_or_phone, code, expires_at) VALUES (?, ?, ?)',
        [email, code, expiresAt]
    );

    const sendResult = await sendVerificationEmail(email, code);

    res.json({
        success: true,
        message: 'New code sent'
    });
});

// Login route
router.post('/login', async (req, res) => {
    const { emailOrPhone, password, rememberMe } = req.body;

    if (!emailOrPhone || !password) {
        return res.status(400).json({ message: 'Email/phone and password are required' });
    }

    // Find user
    db.get('SELECT * FROM users WHERE email_or_phone = ?', [emailOrPhone], async (err, user) => {
        if (err) {
            return res.status(500).json({ message: 'Database error' });
        }

        if (!user) {
            return res.status(401).json({ message: 'Invalid credentials' });
        }

        // Check if account is verified
        if (!user.verified) {
            return res.status(403).json({
                message: 'Account not verified. Please check your email.',
                needsVerification: true,
                email: user.email_or_phone
            });
        }

        try {
            // Check password
            const passwordMatch = await bcrypt.compare(password, user.password_hash);

            if (!passwordMatch) {
                return res.status(401).json({ message: 'Invalid credentials' });
            }

            // Update last login
            db.run('UPDATE users SET last_login = datetime("now") WHERE id = ?', [user.id]);

            // Create JWT token
            const token = jwt.sign(
                { userId: user.id, email: user.email_or_phone },
                process.env.JWT_SECRET || 'your-secret-key',
                { expiresIn: rememberMe ? '30d' : '1d' }
            );

            res.json({
                success: true,
                message: 'Login successful',
                token,
                user: {
                    id: user.id,
                    email: user.email_or_phone
                }
            });
        } catch (error) {
            res.status(500).json({ message: 'Error verifying password' });
        }
    });
});

// Forgot password - request reset code via email
router.post('/forgot-password', async (req, res) => {
    const { emailOrPhone } = req.body;

    if (!emailOrPhone) {
        return res.status(400).json({ message: 'Email is required' });
    }

    // Check if user exists
    db.get('SELECT * FROM users WHERE email_or_phone = ?', [emailOrPhone], async (err, user) => {
        if (err) {
            return res.status(500).json({ message: 'Database error' });
        }

        if (!user) {
            return res.json({
                success: true,
                message: 'If the account exists, a reset code has been sent'
            });
        }

        // Generate reset code
        const code = generateVerificationCode();
        const expiresAt = new Date(Date.now() + 10 * 60 * 1000); // 10 minutes

        // Save reset code
        db.run(
            'INSERT INTO verification_codes (email_or_phone, code, expires_at) VALUES (?, ?, ?)',
            [emailOrPhone, code, expiresAt.toISOString()],
            async function(err) {
                if (err) {
                    return res.status(500).json({ message: 'Error saving reset code' });
                }

                const sendResult = await sendPasswordResetEmail(emailOrPhone, code);

                if (sendResult.success) {
                    console.log(`✅ Reset code sent to ${emailOrPhone}`);
                } else {
                    console.log(`📧 Reset code for ${emailOrPhone}: ${code}`);
                }

                res.json({
                    success: true,
                    method: 'email',
                    message: 'تم إرسال رمز إعادة التعيين على الإيميل',
                    devCode: process.env.NODE_ENV === 'development' && !sendResult.success ? code : undefined
                });
            }
        );
    });
});

// Reset password with code
router.post('/reset-password', async (req, res) => {
    const { emailOrPhone, code, newPassword } = req.body;

    if (!emailOrPhone || !code || !newPassword) {
        return res.status(400).json({ message: 'All fields are required' });
    }

    // Verify code
    db.get(
        `SELECT * FROM verification_codes
         WHERE email_or_phone = ? AND code = ? AND used = 0 AND expires_at > datetime('now')
         ORDER BY created_at DESC LIMIT 1`,
        [emailOrPhone, code],
        async (err, codeRecord) => {
            if (err) {
                return res.status(500).json({ message: 'Database error' });
            }

            if (!codeRecord) {
                return res.status(400).json({ message: 'Invalid or expired reset code' });
            }

            // Mark code as used
            db.run('UPDATE verification_codes SET used = 1 WHERE id = ?', [codeRecord.id]);

            try {
                // Hash new password
                const passwordHash = await bcrypt.hash(newPassword, 10);

                // Update password
                db.run(
                    'UPDATE users SET password_hash = ? WHERE email_or_phone = ?',
                    [passwordHash, emailOrPhone],
                    function(err) {
                        if (err) {
                            return res.status(500).json({ message: 'Error updating password' });
                        }

                        res.json({
                            success: true,
                            message: 'Password updated successfully'
                        });
                    }
                );
            } catch (error) {
                res.status(500).json({ message: 'Error hashing password' });
            }
        }
    );
});

// Middleware to verify JWT token
function verifyToken(req, res, next) {
    const token = req.headers['authorization']?.split(' ')[1];

    if (!token) {
        return res.status(401).json({ message: 'No token provided' });
    }

    jwt.verify(token, process.env.JWT_SECRET || 'your-secret-key', (err, decoded) => {
        if (err) {
            return res.status(401).json({ message: 'Invalid token' });
        }

        req.userId = decoded.userId;
        next();
    });
}

// Save FCM token (protected route)
router.post('/fcm-token', verifyToken, (req, res) => {
    const { token } = req.body;

    if (!token) {
        return res.status(400).json({ message: 'FCM token is required' });
    }

    db.run('UPDATE users SET fcm_token = ? WHERE id = ?', [token, req.userId], function(err) {
        if (err) {
            return res.status(500).json({ message: 'Database error' });
        }

        res.json({
            success: true,
            message: 'FCM token saved'
        });
    });
});

// Get user profile (protected route)
router.get('/profile', verifyToken, (req, res) => {
    db.get('SELECT id, email_or_phone, username, shop_name, shop_logo, shop_cover, created_at, last_login FROM users WHERE id = ?', [req.userId], (err, user) => {
        if (err) {
            return res.status(500).json({ message: 'Database error' });
        }

        if (!user) {
            return res.status(404).json({ message: 'User not found' });
        }

        res.json({
            success: true,
            user
        });
    });
});

// Update user profile (protected route)
router.put('/profile', verifyToken, (req, res) => {
    const { shop_name, shop_logo, shop_cover } = req.body;

    // Build dynamic update
    const fields = [];
    const values = [];
    if (shop_name !== undefined) { fields.push('shop_name = ?'); values.push(shop_name || null); }
    if (shop_logo !== undefined) { fields.push('shop_logo = ?'); values.push(shop_logo || null); }
    if (shop_cover !== undefined) { fields.push('shop_cover = ?'); values.push(shop_cover || null); }

    if (fields.length === 0) {
        return res.status(400).json({ message: 'No fields to update' });
    }

    values.push(req.userId);
    db.run(`UPDATE users SET ${fields.join(', ')} WHERE id = ?`, values, function(err) {
        if (err) {
            return res.status(500).json({ message: 'Database error' });
        }

        res.json({
            success: true,
            message: 'Profile updated successfully'
        });
    });
});

// Get dashboard stats (protected route)
router.get('/stats', verifyToken, (req, res) => {
    const userId = req.userId;

    db.get('SELECT COUNT(*) as count FROM clients WHERE user_id = ?', [userId], (err, clients) => {
        if (err) return res.status(500).json({ message: 'Database error' });

        db.get('SELECT COUNT(*) as count FROM places WHERE user_id = ?', [userId], (err, places) => {
            if (err) return res.status(500).json({ message: 'Database error' });

            db.get('SELECT COUNT(*) as count FROM products WHERE user_id = ?', [userId], (err, products) => {
                if (err) return res.status(500).json({ message: 'Database error' });

                db.get('SELECT username, shop_name, shop_logo, shop_cover FROM users WHERE id = ?', [userId], (err, user) => {
                    if (err) return res.status(500).json({ message: 'Database error' });

                    res.json({
                        success: true,
                        stats: {
                            clients: clients.count,
                            places: places.count,
                            products: products.count,
                            username: user ? user.username : '',
                            shopName: user ? user.shop_name : '',
                            shopLogo: user ? user.shop_logo : '',
                            shopCover: user ? user.shop_cover : ''
                        }
                    });
                });
            });
        });
    });
});

module.exports = router;
