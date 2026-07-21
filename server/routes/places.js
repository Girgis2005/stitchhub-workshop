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

// Add new place
router.post('/', verifyToken, (req, res) => {
    const { name, district, notes, curtains } = req.body;

    if (!name || !district) {
        return res.status(400).json({ message: 'Name and district are required' });
    }

    // Validate and store curtains as JSON string
    let curtainsJson = null;
    if (curtains) {
        try {
            const parsed = typeof curtains === 'string' ? JSON.parse(curtains) : curtains;
            curtainsJson = JSON.stringify(parsed);
        } catch (e) {
            curtainsJson = null;
        }
    }

    db.run(
        `INSERT INTO places (name, district, notes, curtains, user_id)
         VALUES (?, ?, ?, ?, ?)`,
        [name, district, notes || null, curtainsJson, req.userId],
        function(err) {
            if (err) {
                console.error('Error adding place:', err);
                return res.status(500).json({ message: 'Error adding place' });
            }

            res.json({
                success: true,
                message: 'Place added successfully',
                placeId: this.lastID
            });
        }
    );
});

// Get all places for current user
router.get('/', verifyToken, (req, res) => {
    const search = req.query.search || '';

    let query = 'SELECT * FROM places WHERE user_id = ?';
    let params = [req.userId];

    if (search) {
        query += ' AND (name LIKE ? OR district LIKE ?)';
        const searchParam = `%${search}%`;
        params.push(searchParam, searchParam);
    }

    query += ' ORDER BY created_at DESC';

    db.all(query, params, (err, places) => {
        if (err) {
            console.error('Error fetching places:', err);
            return res.status(500).json({ message: 'Error fetching places' });
        }

        // Parse curtains JSON for each place
        const parsedPlaces = (places || []).map(p => {
            if (p.curtains) {
                try { p.curtains = JSON.parse(p.curtains); } catch (e) { p.curtains = null; }
            }
            return p;
        });

        res.json({
            success: true,
            places: parsedPlaces
        });
    });
});

// Get single place by ID
router.get('/:id', verifyToken, (req, res) => {
    db.get(
        'SELECT * FROM places WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        (err, place) => {
            if (err) {
                console.error('Error fetching place:', err);
                return res.status(500).json({ message: 'Error fetching place' });
            }

            if (!place) {
                return res.status(404).json({ message: 'Place not found' });
            }

            // Parse curtains JSON
            if (place.curtains) {
                try { place.curtains = JSON.parse(place.curtains); } catch (e) { place.curtains = null; }
            }

            res.json({
                success: true,
                place
            });
        }
    );
});

// Update place
router.put('/:id', verifyToken, (req, res) => {
    const { name, district, notes, curtains } = req.body;

    if (!name || !district) {
        return res.status(400).json({ message: 'Name and district are required' });
    }

    // Validate and store curtains as JSON string
    let curtainsJson = null;
    if (curtains) {
        try {
            const parsed = typeof curtains === 'string' ? JSON.parse(curtains) : curtains;
            curtainsJson = JSON.stringify(parsed);
        } catch (e) {
            curtainsJson = null;
        }
    }

    db.run(
        `UPDATE places
         SET name = ?, district = ?, notes = ?, curtains = ?
         WHERE id = ? AND user_id = ?`,
        [name, district, notes || null, curtainsJson, req.params.id, req.userId],
        function(err) {
            if (err) {
                console.error('Error updating place:', err);
                return res.status(500).json({ message: 'Error updating place' });
            }

            if (this.changes === 0) {
                return res.status(404).json({ message: 'Place not found' });
            }

            res.json({
                success: true,
                message: 'Place updated successfully'
            });
        }
    );
});

// Delete place
router.delete('/:id', verifyToken, (req, res) => {
    db.run(
        'DELETE FROM places WHERE id = ? AND user_id = ?',
        [req.params.id, req.userId],
        function(err) {
            if (err) {
                console.error('Error deleting place:', err);
                return res.status(500).json({ message: 'Error deleting place' });
            }

            if (this.changes === 0) {
                return res.status(404).json({ message: 'Place not found' });
            }

            res.json({
                success: true,
                message: 'Place deleted successfully'
            });
        }
    );
});

module.exports = router;
