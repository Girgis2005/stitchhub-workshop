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

// Add new client
router.post('/', verifyToken, (req, res) => {
    const { name, phone, church_name, district, rank, measurements } = req.body;

    if (!name || !phone || !rank) {
        return res.status(400).json({ message: 'Name, phone, and rank are required' });
    }

    const measurementsJson = JSON.stringify(measurements || {});

    db.run(
        `INSERT INTO clients (name, phone, church_name, district, rank, measurements, user_id)
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [name, phone, church_name || null, district || null, rank, measurementsJson, req.userId],
        function(err) {
            if (err) {
                console.error('Error adding client:', err);
                return res.status(500).json({ message: 'Error adding client' });
            }

            res.json({
                success: true,
                message: 'Client added successfully',
                clientId: this.lastID
            });
        }
    );
});

// Get all clients for current user
router.get('/', verifyToken, (req, res) => {
    const search = req.query.search || '';

    let query = 'SELECT * FROM clients WHERE user_id = ?';
    let params = [req.userId];

    if (search) {
        query += ' AND (name LIKE ? OR phone LIKE ? OR church_name LIKE ? OR district LIKE ? OR rank LIKE ?)';
        const searchParam = `%${search}%`;
        params.push(searchParam, searchParam, searchParam, searchParam, searchParam);
    }

    query += ' ORDER BY created_at DESC';

    db.all(query, params, (err, clients) => {
        if (err) {
            console.error('Error fetching clients:', err);
            return res.status(500).json({ message: 'Error fetching clients' });
        }

        // Parse measurements JSON for each client
        const clientsWithMeasurements = clients.map(client => ({
            ...client,
            measurements: client.measurements ? JSON.parse(client.measurements) : {}
        }));

        res.json({
            success: true,
            clients: clientsWithMeasurements
        });
    });
});

// Get single client by ID
router.get('/:id', verifyToken, (req, res) => {
    db.get(
        'SELECT * FROM clients WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        (err, client) => {
            if (err) {
                console.error('Error fetching client:', err);
                return res.status(500).json({ message: 'Error fetching client' });
            }

            if (!client) {
                return res.status(404).json({ message: 'Client not found' });
            }

            res.json({
                success: true,
                client: {
                    ...client,
                    measurements: client.measurements ? JSON.parse(client.measurements) : {}
                }
            });
        }
    );
});

// Update client
router.put('/:id', verifyToken, (req, res) => {
    const { name, phone, church_name, district, rank, measurements } = req.body;

    if (!name || !phone || !rank) {
        return res.status(400).json({ message: 'Name, phone, and rank are required' });
    }

    const measurementsJson = JSON.stringify(measurements || {});

    db.run(
        `UPDATE clients
         SET name = ?, phone = ?, church_name = ?, district = ?, rank = ?, measurements = ?, updated_at = CURRENT_TIMESTAMP
         WHERE id = ? AND user_id = ?`,
        [name, phone, church_name || null, district || null, rank, measurementsJson, req.params.id, req.userId],
        function(err) {
            if (err) {
                console.error('Error updating client:', err);
                return res.status(500).json({ message: 'Error updating client' });
            }

            if (this.changes === 0) {
                return res.status(404).json({ message: 'Client not found' });
            }

            res.json({
                success: true,
                message: 'Client updated successfully'
            });
        }
    );
});

// Delete client
router.delete('/:id', verifyToken, (req, res) => {
    db.run(
        'DELETE FROM clients WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        function(err) {
            if (err) {
                console.error('Error deleting client:', err);
                return res.status(500).json({ message: 'Error deleting client' });
            }

            if (this.changes === 0) {
                return res.status(404).json({ message: 'Client not found' });
            }

            res.json({
                success: true,
                message: 'Client deleted successfully'
            });
        }
    );
});

module.exports = router;
