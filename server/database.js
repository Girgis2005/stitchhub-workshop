const sqlite3 = require('sqlite3').verbose();
const path = require('path');

// Create database connection
const dbPath = path.join(__dirname, 'users.db');
const db = new sqlite3.Database(dbPath, (err) => {
    if (err) {
        console.error('Error opening database:', err.message);
    } else {
        console.log('Connected to SQLite database');
        initDatabase();
    }
});

// Initialize database tables
function initDatabase() {
    // Users table
    db.run(`
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email_or_phone TEXT UNIQUE NOT NULL,
            username TEXT,
            password_hash TEXT NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            last_login DATETIME
        )
    `, (err) => {
        if (err) {
            console.error('Error creating users table:', err.message);
        } else {
            console.log('Users table ready');

            // Add username column if it doesn't exist (for existing databases)
            db.run(`ALTER TABLE users ADD COLUMN username TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding username column:', err.message);
                }
            });

            // Add phone column if it doesn't exist
            db.run(`ALTER TABLE users ADD COLUMN phone TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding phone column:', err.message);
                }
            });

            // Add shop_name column if it doesn't exist
            db.run(`ALTER TABLE users ADD COLUMN shop_name TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding shop_name column:', err.message);
                }
            });

            // Add shop_logo column if it doesn't exist
            db.run(`ALTER TABLE users ADD COLUMN shop_logo TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding shop_logo column:', err.message);
                }
            });

            // Add shop_cover column if it doesn't exist
            db.run(`ALTER TABLE users ADD COLUMN shop_cover TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding shop_cover column:', err.message);
                }
            });

            // Add verified column if it doesn't exist
            db.run(`ALTER TABLE users ADD COLUMN verified INTEGER DEFAULT 0`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding verified column:', err.message);
                }
            });

            // Add fcm_token column if it doesn't exist
            db.run(`ALTER TABLE users ADD COLUMN fcm_token TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding fcm_token column:', err.message);
                }
            });
        }
    });

    // Verification codes table
    db.run(`
        CREATE TABLE IF NOT EXISTS verification_codes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            email_or_phone TEXT NOT NULL,
            code TEXT NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            expires_at DATETIME NOT NULL,
            used BOOLEAN DEFAULT 0
        )
    `, (err) => {
        if (err) {
            console.error('Error creating verification_codes table:', err.message);
        } else {
            console.log('Verification codes table ready');
        }
    });

    // Clients table
    db.run(`
        CREATE TABLE IF NOT EXISTS clients (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            phone TEXT NOT NULL,
            church_name TEXT,
            district TEXT,
            rank TEXT NOT NULL,
            measurements TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            user_id INTEGER,
            FOREIGN KEY (user_id) REFERENCES users(id)
        )
    `, (err) => {
        if (err) {
            console.error('Error creating clients table:', err.message);
        } else {
            console.log('Clients table ready');
        }
    });

    // Places table
    db.run(`
        CREATE TABLE IF NOT EXISTS places (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            district TEXT,
            notes TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            user_id INTEGER,
            FOREIGN KEY (user_id) REFERENCES users(id)
        )
    `, (err) => {
        if (err) {
            console.error('Error creating places table:', err.message);
        } else {
            console.log('Places table ready');

            // Add curtains column if it doesn't exist
            db.run(`ALTER TABLE places ADD COLUMN curtains TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding curtains column:', err.message);
                }
            });
        }
    });

    // Orders table
    db.run(`
        CREATE TABLE IF NOT EXISTS orders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            client_id INTEGER,
            place_id INTEGER,
            description TEXT NOT NULL,
            notes TEXT,
            price REAL DEFAULT 0,
            paid REAL DEFAULT 0,
            status TEXT DEFAULT 'new',
            priority TEXT DEFAULT 'normal',
            deadline TEXT,
            reminder_days TEXT,
            design_image TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            completed_at DATETIME,
            user_id INTEGER,
            FOREIGN KEY (user_id) REFERENCES users(id),
            FOREIGN KEY (client_id) REFERENCES clients(id),
            FOREIGN KEY (place_id) REFERENCES places(id)
        )
    `, (err) => {
        if (err) {
            console.error('Error creating orders table:', err.message);
        } else {
            console.log('Orders table ready');
        }
    });

    // Categories table
    db.run(`
        CREATE TABLE IF NOT EXISTS categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            icon TEXT,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            user_id INTEGER,
            FOREIGN KEY (user_id) REFERENCES users(id)
        )
    `, (err) => {
        if (err) {
            console.error('Error creating categories table:', err.message);
        } else {
            console.log('Categories table ready');
        }
    });

    // Products table
    db.run(`
        CREATE TABLE IF NOT EXISTS products (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            description TEXT,
            price REAL,
            category TEXT,
            stock INTEGER DEFAULT 0,
            image TEXT,
            cover_image_index INTEGER DEFAULT 0,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            user_id INTEGER,
            FOREIGN KEY (user_id) REFERENCES users(id)
        )
    `, (err) => {
        if (err) {
            console.error('Error creating products table:', err.message);
        } else {
            console.log('Products table ready');

            // Add image column if it doesn't exist (for existing databases)
            db.run(`ALTER TABLE products ADD COLUMN image TEXT`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding image column:', err.message);
                }
            });

            // Add cover_image_index column if it doesn't exist
            db.run(`ALTER TABLE products ADD COLUMN cover_image_index INTEGER DEFAULT 0`, (err) => {
                if (err && !err.message.includes('duplicate column')) {
                    console.error('Error adding cover_image_index column:', err.message);
                }
            });
        }
    });
}

module.exports = db;
