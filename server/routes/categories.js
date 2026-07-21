const express = require('express');
const jwt = require('jsonwebtoken');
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

// Add new category
router.post('/', verifyToken, (req, res) => {
    const { name, icon } = req.body;

    if (!name) {
        return res.status(400).json({ message: 'Category name is required' });
    }

    db.run(
        `INSERT INTO categories (name, icon, user_id)
         VALUES (?, ?, ?)`,
        [name, icon || '📦', req.userId],
        function(err) {
            if (err) {
                console.error('Error adding category:', err);
                return res.status(500).json({ message: 'Error adding category' });
            }

            res.json({
                success: true,
                message: 'Category added successfully',
                categoryId: this.lastID
            });
        }
    );
});

// Get all categories for current user
router.get('/', verifyToken, (req, res) => {
    db.all(
        'SELECT * FROM categories WHERE user_id = ? ORDER BY created_at ASC',
        [req.userId],
        (err, categories) => {
            if (err) {
                console.error('Error fetching categories:', err);
                return res.status(500).json({ message: 'Error fetching categories' });
            }

            res.json({
                success: true,
                categories
            });
        }
    );
});

// Get single category by ID
router.get('/:id', verifyToken, (req, res) => {
    db.get(
        'SELECT * FROM categories WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        (err, category) => {
            if (err) {
                console.error('Error fetching category:', err);
                return res.status(500).json({ message: 'Error fetching category' });
            }

            if (!category) {
                return res.status(404).json({ message: 'Category not found' });
            }

            res.json({
                success: true,
                category
            });
        }
    );
});

// Update category
router.put('/:id', verifyToken, (req, res) => {
    const { name, icon } = req.body;

    if (!name) {
        return res.status(400).json({ message: 'Category name is required' });
    }

    db.run(
        `UPDATE categories
         SET name = ?, icon = ?
         WHERE id = ? AND user_id = ?`,
        [name, icon || '📦', req.params.id, req.userId],
        function(err) {
            if (err) {
                console.error('Error updating category:', err);
                return res.status(500).json({ message: 'Error updating category' });
            }

            if (this.changes === 0) {
                return res.status(404).json({ message: 'Category not found' });
            }

            res.json({
                success: true,
                message: 'Category updated successfully'
            });
        }
    );
});

// Delete category
router.delete('/:id', verifyToken, (req, res) => {
    // First check if there are products in this category
    db.get(
        'SELECT name FROM categories WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        (err, category) => {
            if (err) {
                console.error('Error fetching category:', err);
                return res.status(500).json({ message: 'Error deleting category' });
            }

            if (!category) {
                return res.status(404).json({ message: 'Category not found' });
            }

            // Check for products in this category
            db.get(
                'SELECT COUNT(*) as count FROM products WHERE category = ? AND user_id = ?',
                [category.name, req.userId],
                (err, result) => {
                    if (err) {
                        console.error('Error checking products:', err);
                        return res.status(500).json({ message: 'Error deleting category' });
                    }

                    if (result.count > 0) {
                        return res.status(400).json({
                            message: 'Cannot delete category with existing products. Please delete all products in this category first.'
                        });
                    }

                    // Delete category
                    db.run(
                        'DELETE FROM categories WHERE id = ? AND user_id = ?',
                        [req.params.id, req.userId],
                        function(err) {
                            if (err) {
                                console.error('Error deleting category:', err);
                                return res.status(500).json({ message: 'Error deleting category' });
                            }

                            res.json({
                                success: true,
                                message: 'Category deleted successfully'
                            });
                        }
                    );
                }
            );
        }
    );
});

module.exports = router;
