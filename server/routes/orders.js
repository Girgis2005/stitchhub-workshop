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

// Get stats summary (must be before /:id route)
router.get('/stats/summary', verifyToken, (req, res) => {
    const query = `
        SELECT
            COALESCE(SUM(CASE WHEN status = 'new' THEN 1 ELSE 0 END), 0) as new,
            COALESCE(SUM(CASE WHEN status = 'in_progress' THEN 1 ELSE 0 END), 0) as in_progress,
            COALESCE(SUM(CASE WHEN status = 'ready' THEN 1 ELSE 0 END), 0) as ready,
            COALESCE(SUM(CASE WHEN status = 'delivered' THEN 1 ELSE 0 END), 0) as delivered,
            COALESCE(SUM(CASE WHEN status = 'cancelled' THEN 1 ELSE 0 END), 0) as cancelled,
            COALESCE(SUM(CASE WHEN deadline < datetime('now') AND status NOT IN ('delivered', 'cancelled') THEN 1 ELSE 0 END), 0) as overdue,
            COUNT(*) as total
        FROM orders
        WHERE user_id = ?
    `;

    db.get(query, [req.userId], (err, stats) => {
        if (err) {
            console.error('Error fetching order stats:', err);
            return res.status(500).json({ message: 'Error fetching order stats' });
        }

        res.json({
            success: true,
            stats: stats
        });
    });
});

// Create new order
router.post('/', verifyToken, (req, res) => {
    const { client_id, place_id, description, notes, price, paid, status, priority, deadline, reminder_days, design_image } = req.body;

    if (!description) {
        return res.status(400).json({ message: 'Description is required' });
    }

    const reminderDaysJson = reminder_days ? JSON.stringify(reminder_days) : null;

    db.run(
        `INSERT INTO orders (client_id, place_id, description, notes, price, paid, status, priority, deadline, reminder_days, design_image, user_id)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
        [
            client_id || null,
            place_id || null,
            description,
            notes || null,
            price || 0,
            paid || 0,
            status || 'new',
            priority || 'normal',
            deadline || null,
            reminderDaysJson,
            design_image || null,
            req.userId
        ],
        function(err) {
            if (err) {
                console.error('Error adding order:', err);
                return res.status(500).json({ message: 'Error adding order' });
            }

            res.json({
                success: true,
                message: 'Order added successfully',
                orderId: this.lastID
            });
        }
    );
});

// Get all orders for current user
router.get('/', verifyToken, (req, res) => {
    const { search, status, priority, client_id, upcoming, overdue } = req.query;

    let query = `
        SELECT o.*,
               c.name as client_name,
               p.name as place_name
        FROM orders o
        LEFT JOIN clients c ON o.client_id = c.id
        LEFT JOIN places p ON o.place_id = p.id
        WHERE o.user_id = ?
    `;
    let params = [req.userId];

    if (search) {
        query += ' AND (o.description LIKE ? OR o.notes LIKE ?)';
        const searchParam = `%${search}%`;
        params.push(searchParam, searchParam);
    }

    if (status) {
        query += ' AND o.status = ?';
        params.push(status);
    }

    if (priority) {
        query += ' AND o.priority = ?';
        params.push(priority);
    }

    if (client_id) {
        query += ' AND o.client_id = ?';
        params.push(client_id);
    }

    if (upcoming === 'true') {
        query += " AND o.deadline IS NOT NULL AND o.deadline BETWEEN datetime('now') AND datetime('now', '+7 days') AND o.status NOT IN ('delivered', 'cancelled')";
    }

    if (overdue === 'true') {
        query += " AND o.deadline IS NOT NULL AND o.deadline < datetime('now') AND o.status NOT IN ('delivered', 'cancelled')";
    }

    query += `
        ORDER BY
            CASE WHEN o.deadline IS NOT NULL AND o.deadline < datetime('now') AND o.status NOT IN ('delivered', 'cancelled') THEN 0 ELSE 1 END ASC,
            CASE WHEN o.deadline IS NOT NULL THEN o.deadline END ASC,
            o.created_at DESC
    `;

    db.all(query, params, (err, orders) => {
        if (err) {
            console.error('Error fetching orders:', err);
            return res.status(500).json({ message: 'Error fetching orders' });
        }

        // Parse reminder_days JSON for each order
        const parsedOrders = orders.map(order => ({
            ...order,
            reminder_days: order.reminder_days ? JSON.parse(order.reminder_days) : []
        }));

        res.json({
            success: true,
            orders: parsedOrders
        });
    });
});

// Get single order by ID
router.get('/:id', verifyToken, (req, res) => {
    db.get(
        `SELECT o.*,
                c.name as client_name,
                p.name as place_name
         FROM orders o
         LEFT JOIN clients c ON o.client_id = c.id
         LEFT JOIN places p ON o.place_id = p.id
         WHERE o.id = ? AND o.user_id = ?`,
        [req.params.id, req.userId],
        (err, order) => {
            if (err) {
                console.error('Error fetching order:', err);
                return res.status(500).json({ message: 'Error fetching order' });
            }

            if (!order) {
                return res.status(404).json({ message: 'Order not found' });
            }

            res.json({
                success: true,
                order: {
                    ...order,
                    reminder_days: order.reminder_days ? JSON.parse(order.reminder_days) : []
                }
            });
        }
    );
});

// Update order
router.put('/:id', verifyToken, (req, res) => {
    const { client_id, place_id, description, notes, price, paid, status, priority, deadline, reminder_days, design_image } = req.body;

    if (!description) {
        return res.status(400).json({ message: 'Description is required' });
    }

    const reminderDaysJson = reminder_days ? JSON.stringify(reminder_days) : null;

    // Check if status is changing to 'delivered' to set completed_at
    db.get(
        'SELECT status FROM orders WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        (err, existing) => {
            if (err) {
                console.error('Error fetching order:', err);
                return res.status(500).json({ message: 'Error fetching order' });
            }

            if (!existing) {
                return res.status(404).json({ message: 'Order not found' });
            }

            let completedAt = null;
            if (status === 'delivered' && existing.status !== 'delivered') {
                completedAt = new Date().toISOString();
            }

            // If already delivered and staying delivered, keep the existing completed_at
            const completedAtClause = completedAt
                ? ', completed_at = ?'
                : (status !== 'delivered' ? ', completed_at = NULL' : '');

            let updateQuery = `
                UPDATE orders
                SET client_id = ?, place_id = ?, description = ?, notes = ?, price = ?, paid = ?,
                    status = ?, priority = ?, deadline = ?, reminder_days = ?, design_image = ?,
                    updated_at = CURRENT_TIMESTAMP${completedAtClause}
                WHERE id = ? AND user_id = ?
            `;

            let updateParams = [
                client_id || null,
                place_id || null,
                description,
                notes || null,
                price || 0,
                paid || 0,
                status || 'new',
                priority || 'normal',
                deadline || null,
                reminderDaysJson,
                design_image || null
            ];

            if (completedAt) {
                updateParams.push(completedAt);
            }

            updateParams.push(req.params.id, req.userId);

            db.run(updateQuery, updateParams, function(err) {
                if (err) {
                    console.error('Error updating order:', err);
                    return res.status(500).json({ message: 'Error updating order' });
                }

                if (this.changes === 0) {
                    return res.status(404).json({ message: 'Order not found' });
                }

                res.json({
                    success: true,
                    message: 'Order updated successfully'
                });
            });
        }
    );
});

// Delete order
router.delete('/:id', verifyToken, (req, res) => {
    db.run(
        'DELETE FROM orders WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        function(err) {
            if (err) {
                console.error('Error deleting order:', err);
                return res.status(500).json({ message: 'Error deleting order' });
            }

            if (this.changes === 0) {
                return res.status(404).json({ message: 'Order not found' });
            }

            res.json({
                success: true,
                message: 'Order deleted successfully'
            });
        }
    );
});

module.exports = router;
