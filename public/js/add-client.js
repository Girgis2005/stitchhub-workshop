// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

// Show/hide measurements based on rank selection
function showMeasurements(rank) {
    // Hide all measurement sections
    document.querySelectorAll('.measurements-section').forEach(section => {
        section.classList.remove('active');
    });

    // Show selected rank's measurements
    if (rank) {
        const measurementSection = document.getElementById(`measurements-${rank}`);
        if (measurementSection) {
            measurementSection.classList.add('active');
        }
    }
}

// Collect measurements based on selected rank
function getMeasurements(rank, formData) {
    const measurements = {};

    if (rank === 'shamas') {
        measurements.height = formData.get('shamas_height') || '';
        measurements.width = formData.get('shamas_width') || '';
        measurements.chest_upper = formData.get('shamas_chest_upper') || '';
        measurements.chest_lower = formData.get('shamas_chest_lower') || '';
        measurements.sleeve = formData.get('shamas_sleeve') || '';
    } else if (rank === 'kahen') {
        measurements.height = formData.get('kahen_height') || '';
        measurements.width = formData.get('kahen_width') || '';
        measurements.chest_upper = formData.get('kahen_chest_upper') || '';
        measurements.chest_lower = formData.get('kahen_chest_lower') || '';
        measurements.sleeve = formData.get('kahen_sleeve') || '';
        measurements.head = formData.get('kahen_head') || '';
    } else if (rank === 'osgof') {
        measurements.height = formData.get('osgof_height') || '';
        measurements.width = formData.get('osgof_width') || '';
        measurements.chest_upper = formData.get('osgof_chest_upper') || '';
        measurements.chest_lower = formData.get('osgof_chest_lower') || '';
        measurements.sleeve = formData.get('osgof_sleeve') || '';
        measurements.cap = formData.get('osgof_cap') || '';
    }

    return measurements;
}

// Handle form submission
document.getElementById('addClientForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const formData = new FormData(this);
    const submitBtn = document.getElementById('submitBtn');

    const clientData = {
        name: formData.get('clientName'),
        phone: formData.get('phone'),
        church_name: formData.get('churchName'),
        district: formData.get('district'),
        rank: formData.get('rank'),
        measurements: getMeasurements(formData.get('rank'), formData)
    };

    setButtonLoading(submitBtn, true);

    try {
        const response = await fetch('/api/clients', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${token}`
            },
            body: JSON.stringify(clientData)
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم إضافة العميل بنجاح!' : 'Client added successfully!',
                currentLang === 'ar' ? 'نجح' : 'Success'
            );
            setTimeout(() => {
                window.location.href = '/clients';
            }, 1500);
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في إضافة العميل' : 'Error adding client'));
            setButtonLoading(submitBtn, false);
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ، حاول مرة أخرى' : 'An error occurred, please try again');
        setButtonLoading(submitBtn, false);
    }
});
