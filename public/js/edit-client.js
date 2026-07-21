// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

// Get client ID from URL
const urlParts = window.location.pathname.split('/');
const clientId = urlParts[urlParts.length - 1];

if (!clientId || isNaN(clientId)) {
    toast.error(currentLang === 'ar' ? 'معرف العميل غير صحيح' : 'Invalid client ID');
    setTimeout(() => {
        window.location.href = '/clients';
    }, 2000);
}

// Load client data
async function loadClientData() {
    try {
        const response = await fetch(`/api/clients/${clientId}`, {
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            const client = data.client;

            // Fill basic info
            document.getElementById('name').value = client.name;
            document.getElementById('phone').value = client.phone;
            document.getElementById('churchName').value = client.church_name || '';
            document.getElementById('district').value = client.district || '';
            document.getElementById('rank').value = client.rank;

            // Parse measurements
            let measurements = {};
            try {
                measurements = JSON.parse(client.measurements || '{}');
            } catch (e) {
                console.error('Error parsing measurements:', e);
            }

            // Show measurements section
            showMeasurements();

            // Fill measurements based on rank
            if (client.rank === 'shamas') {
                document.querySelector('[name="shamas_height"]').value = measurements.height || '';
                document.querySelector('[name="shamas_width"]').value = measurements.width || '';
                document.querySelector('[name="shamas_chest_upper"]').value = measurements.chest_upper || '';
                document.querySelector('[name="shamas_chest_lower"]').value = measurements.chest_lower || '';
                document.querySelector('[name="shamas_sleeve"]').value = measurements.sleeve || '';
            } else if (client.rank === 'kahen') {
                document.querySelector('[name="kahen_height"]').value = measurements.height || '';
                document.querySelector('[name="kahen_width"]').value = measurements.width || '';
                document.querySelector('[name="kahen_chest_upper"]').value = measurements.chest_upper || '';
                document.querySelector('[name="kahen_chest_lower"]').value = measurements.chest_lower || '';
                document.querySelector('[name="kahen_sleeve"]').value = measurements.sleeve || '';
                document.querySelector('[name="kahen_head"]').value = measurements.head || '';
            } else if (client.rank === 'osgof') {
                document.querySelector('[name="osgof_height"]').value = measurements.height || '';
                document.querySelector('[name="osgof_width"]').value = measurements.width || '';
                document.querySelector('[name="osgof_chest_upper"]').value = measurements.chest_upper || '';
                document.querySelector('[name="osgof_chest_lower"]').value = measurements.chest_lower || '';
                document.querySelector('[name="osgof_sleeve"]').value = measurements.sleeve || '';
                document.querySelector('[name="osgof_cap"]').value = measurements.cap || '';
            }

            // Hide loading overlay
            document.getElementById('loadingOverlay').classList.remove('active');
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل بيانات العميل' : 'Error loading client data'));
            setTimeout(() => {
                window.location.href = '/clients';
            }, 2000);
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
        setTimeout(() => {
            window.location.href = '/clients';
        }, 2000);
    }
}

// Show/hide measurements based on rank
function showMeasurements() {
    const rank = document.getElementById('rank').value;

    // Hide all measurement sections
    document.querySelectorAll('.measurements-section').forEach(section => {
        section.classList.remove('active');
    });

    // Show selected rank's measurements
    if (rank === 'shamas') {
        document.getElementById('shamasMeasurements').classList.add('active');
    } else if (rank === 'kahen') {
        document.getElementById('kahenMeasurements').classList.add('active');
    } else if (rank === 'osgof') {
        document.getElementById('osgofMeasurements').classList.add('active');
    }
}

// Get measurements based on rank
function getMeasurements(formData, rank) {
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
document.getElementById('editClientForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const formData = new FormData(this);
    const submitBtn = document.getElementById('submitBtn');
    const rank = formData.get('rank');

    if (!rank) {
        toast.error(currentLang === 'ar' ? 'من فضلك اختر الدرجة الكهنوتية' : 'Please select rank');
        return;
    }

    const measurements = getMeasurements(formData, rank);

    const clientData = {
        name: formData.get('name'),
        phone: formData.get('phone'),
        church_name: formData.get('churchName') || '',
        district: formData.get('district') || '',
        rank: rank,
        measurements: JSON.stringify(measurements)
    };

    setButtonLoading(submitBtn, true);

    try {
        const response = await fetch(`/api/clients/${clientId}`, {
            method: 'PUT',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${token}`
            },
            body: JSON.stringify(clientData)
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم تحديث بيانات العميل بنجاح!' : 'Client updated successfully!',
                currentLang === 'ar' ? 'نجح' : 'Success'
            );
            setTimeout(() => {
                window.location.href = '/clients';
            }, 1500);
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحديث البيانات' : 'Error updating client'));
            setButtonLoading(submitBtn, false);
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ، حاول مرة أخرى' : 'An error occurred, please try again');
        setButtonLoading(submitBtn, false);
    }
});

// Load client data when page loads
document.addEventListener('DOMContentLoaded', loadClientData);
