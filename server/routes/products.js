const express = require('express');
const jwt = require('jsonwebtoken');
const multer = require('multer');
const fs = require('fs');
const path = require('path');
const router = express.Router();
const db = require('../database');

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

// Configure multer storage
const storage = multer.diskStorage({
    destination: function(req, file, cb) {
        const tmpDir = path.join(__dirname, '../uploads/tmp');
        fs.mkdirSync(tmpDir, { recursive: true });
        cb(null, tmpDir);
    },
    filename: function(req, file, cb) {
        const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
        const ext = path.extname(file.originalname) || '.jpg';
        cb(null, 'img-' + uniqueSuffix + ext);
    }
});

const upload = multer({
    storage: storage,
    limits: { fileSize: 20 * 1024 * 1024 }, // 20MB per file
    fileFilter: (req, file, cb) => {
        if (file.mimetype.startsWith('image/')) {
            cb(null, true);
        } else {
            cb(new Error('Only image files are allowed'), false);
        }
    }
});

// Helper: move files from tmp to final directory
function moveFilesToProduct(files, userId, productId) {
    const finalDir = path.join(__dirname, '../uploads', String(userId), String(productId));
    fs.mkdirSync(finalDir, { recursive: true });

    const paths = [];
    for (const file of files) {
        const newPath = path.join(finalDir, file.filename);
        fs.renameSync(file.path, newPath);
        paths.push(`/uploads/${userId}/${productId}/${file.filename}`);
    }
    return paths;
}

// Helper: delete product files
function deleteProductFiles(userId, productId) {
    const dir = path.join(__dirname, '../uploads', String(userId), String(productId));
    if (fs.existsSync(dir)) {
        fs.rmSync(dir, { recursive: true, force: true });
    }
}

// Helper: delete specific image files
function deleteImageFiles(imagePaths) {
    for (const imgPath of imagePaths) {
        const fullPath = path.join(__dirname, '..', imgPath);
        if (fs.existsSync(fullPath)) {
            fs.unlinkSync(fullPath);
        }
    }
}

// Add new product
router.post('/', verifyToken, upload.array('images', 50), (req, res) => {
    const { name, description, category, coverImageIndex } = req.body;

    if (!name || !category) {
        return res.status(400).json({ message: 'Name and category are required' });
    }

    db.run(
        `INSERT INTO products (name, description, price, category, stock, image, cover_image_index, user_id)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        [name, description || null, null, category, 0, '[]', coverImageIndex || 0, req.userId],
        function(err) {
            if (err) {
                console.error('Error adding product:', err);
                return res.status(500).json({ message: 'Error adding product' });
            }

            const productId = this.lastID;

            // Move uploaded files to final directory
            let imagePaths = [];
            if (req.files && req.files.length > 0) {
                imagePaths = moveFilesToProduct(req.files, req.userId, productId);
            }

            // Update product with image paths
            db.run(
                'UPDATE products SET image = ? WHERE id = ?',
                [JSON.stringify(imagePaths), productId],
                function(err) {
                    if (err) {
                        console.error('Error updating product images:', err);
                    }

                    res.json({
                        success: true,
                        message: 'Product added successfully',
                        productId: productId
                    });
                }
            );
        }
    );
});

// Get all products for current user
router.get('/', verifyToken, (req, res) => {
    const category = req.query.category;
    const search = req.query.search || '';

    let query = 'SELECT * FROM products WHERE user_id = ?';
    let params = [req.userId];

    if (category) {
        query += ' AND category = ?';
        params.push(category);
    }

    if (search) {
        query += ' AND (name LIKE ? OR description LIKE ?)';
        const searchParam = `%${search}%`;
        params.push(searchParam, searchParam);
    }

    query += ' ORDER BY created_at DESC';

    db.all(query, params, (err, products) => {
        if (err) {
            console.error('Error fetching products:', err);
            return res.status(500).json({ message: 'Error fetching products' });
        }

        res.json({
            success: true,
            products
        });
    });
});

// Get single product by ID
router.get('/:id', verifyToken, (req, res) => {
    db.get(
        'SELECT * FROM products WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        (err, product) => {
            if (err) {
                console.error('Error fetching product:', err);
                return res.status(500).json({ message: 'Error fetching product' });
            }

            if (!product) {
                return res.status(404).json({ message: 'Product not found' });
            }

            res.json({
                success: true,
                product
            });
        }
    );
});

// Update product
router.put('/:id', verifyToken, upload.array('images', 50), (req, res) => {
    const { name, description, category, coverImageIndex, existingImages } = req.body;

    if (!name || !category) {
        return res.status(400).json({ message: 'Name and category are required' });
    }

    // Get current product to find old images
    db.get('SELECT * FROM products WHERE id = ? AND user_id = ?', [req.params.id, req.userId], (err, product) => {
        if (err || !product) {
            return res.status(404).json({ message: 'Product not found' });
        }

        // Parse kept images (ones user didn't remove)
        let keptImages = [];
        try {
            keptImages = JSON.parse(existingImages || '[]');
        } catch (e) {
            keptImages = [];
        }

        // Find old images that were removed
        let oldImages = [];
        try {
            oldImages = JSON.parse(product.image || '[]');
        } catch (e) {
            oldImages = [];
        }

        // Delete removed images from disk
        const removedImages = oldImages.filter(img => !keptImages.includes(img));
        deleteImageFiles(removedImages);

        // Move new uploaded files
        let newPaths = [];
        if (req.files && req.files.length > 0) {
            newPaths = moveFilesToProduct(req.files, req.userId, req.params.id);
        }

        // Combine kept + new
        const allImages = [...keptImages, ...newPaths];

        db.run(
            `UPDATE products
             SET name = ?, description = ?, category = ?, image = ?, cover_image_index = ?
             WHERE id = ? AND user_id = ?`,
            [name, description || null, category, JSON.stringify(allImages), coverImageIndex || 0, req.params.id, req.userId],
            function(err) {
                if (err) {
                    console.error('Error updating product:', err);
                    return res.status(500).json({ message: 'Error updating product' });
                }

                if (this.changes === 0) {
                    return res.status(404).json({ message: 'Product not found' });
                }

                res.json({
                    success: true,
                    message: 'Product updated successfully'
                });
            }
        );
    });
});

// Delete product
router.delete('/:id', verifyToken, (req, res) => {
    // Delete files first
    deleteProductFiles(req.userId, req.params.id);

    db.run(
        'DELETE FROM products WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        function(err) {
            if (err) {
                console.error('Error deleting product:', err);
                return res.status(500).json({ message: 'Error deleting product' });
            }

            if (this.changes === 0) {
                return res.status(404).json({ message: 'Product not found' });
            }

            res.json({
                success: true,
                message: 'Product deleted successfully'
            });
        }
    );
});

module.exports = router;
