// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

// Get place ID from URL
const urlParts = window.location.pathname.split('/');
const placeId = urlParts[urlParts.length - 1];

if (!placeId || isNaN(placeId)) {
    toast.error(currentLang === 'ar' ? 'معرف المكان غير صحيح' : 'Invalid place ID');
    setTimeout(() => {
        window.location.href = '/places';
    }, 2000);
}

// Curtain fields management
function updateCurtainFields() {
    const count = parseInt(document.getElementById('curtainCount').value);
    const container = document.getElementById('curtainsContainer');
    container.innerHTML = '';

    for (let i = 1; i <= count; i++) {
        const div = document.createElement('div');
        div.className = 'curtain-group';
        div.innerHTML = `
            <h4 data-ar="ستر ${i}" data-en="Curtain ${i}">ستر ${i} / Curtain ${i}</h4>
            <p style="font-weight:600; margin:8px 0 4px; color:#555;" data-ar="مقاس القماش" data-en="Fabric Size">مقاس القماش / Fabric Size</p>
            <div class="row">
                <div class="form-group">
                    <label data-ar="العرض (سم)" data-en="Width (cm)">العرض (سم) / Width (cm)</label>
                    <input type="number" id="curtain_${i}_width" placeholder="سم" min="0">
                </div>
                <div class="form-group">
                    <label data-ar="الطول (سم)" data-en="Height (cm)">الطول (سم) / Height (cm)</label>
                    <input type="number" id="curtain_${i}_height" placeholder="سم" min="0">
                </div>
            </div>
            <p style="font-weight:600; margin:8px 0 4px; color:#555;" data-ar="مقاس فتحة الباب" data-en="Door Opening Size">مقاس فتحة الباب / Door Opening Size</p>
            <div class="row">
                <div class="form-group">
                    <label data-ar="العرض (سم)" data-en="Width (cm)">العرض (سم) / Width (cm)</label>
                    <input type="number" id="curtain_${i}_frame_width" placeholder="سم" min="0">
                </div>
                <div class="form-group">
                    <label data-ar="الطول (سم)" data-en="Height (cm)">الطول (سم) / Height (cm)</label>
                    <input type="number" id="curtain_${i}_frame_height" placeholder="سم" min="0">
                </div>
            </div>
        `;
        container.appendChild(div);
    }

    if (typeof applyLanguage === 'function') {
        applyLanguage(currentLang);
    }
}

function collectCurtainsData() {
    const count = parseInt(document.getElementById('curtainCount').value);
    const curtains = [];
    for (let i = 1; i <= count; i++) {
        const width = document.getElementById(`curtain_${i}_width`).value;
        const height = document.getElementById(`curtain_${i}_height`).value;
        const frameWidth = document.getElementById(`curtain_${i}_frame_width`).value;
        const frameHeight = document.getElementById(`curtain_${i}_frame_height`).value;
        curtains.push({
            width: width ? parseInt(width) : 0,
            height: height ? parseInt(height) : 0,
            frame_width: frameWidth ? parseInt(frameWidth) : 0,
            frame_height: frameHeight ? parseInt(frameHeight) : 0
        });
    }
    return curtains;
}

function populateCurtainFields(curtains) {
    if (!curtains || !Array.isArray(curtains) || curtains.length === 0) return;

    document.getElementById('curtainCount').value = curtains.length;
    updateCurtainFields();

    curtains.forEach((curtain, index) => {
        const i = index + 1;
        const widthEl = document.getElementById(`curtain_${i}_width`);
        const heightEl = document.getElementById(`curtain_${i}_height`);
        const frameWidthEl = document.getElementById(`curtain_${i}_frame_width`);
        const frameHeightEl = document.getElementById(`curtain_${i}_frame_height`);
        if (widthEl) widthEl.value = curtain.width || '';
        if (heightEl) heightEl.value = curtain.height || '';
        if (frameWidthEl) frameWidthEl.value = curtain.frame_width || '';
        if (frameHeightEl) frameHeightEl.value = curtain.frame_height || '';
    });
}

// Load place data
async function loadPlaceData() {
    try {
        const response = await fetch(`/api/places/${placeId}`, {
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            const place = data.place;

            // Fill form fields
            document.getElementById('churchName').value = place.name;
            document.getElementById('district').value = place.district || '';
            document.getElementById('notes').value = place.notes || '';

            // Populate curtain fields
            let curtains = place.curtains;
            if (typeof curtains === 'string') {
                try { curtains = JSON.parse(curtains); } catch(e) { curtains = []; }
            }
            populateCurtainFields(curtains || []);

            // Hide loading overlay
            document.getElementById('loadingOverlay').classList.remove('active');
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل بيانات المكان' : 'Error loading place data'));
            setTimeout(() => {
                window.location.href = '/places';
            }, 2000);
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
        setTimeout(() => {
            window.location.href = '/places';
        }, 2000);
    }
}

// Handle form submission
document.getElementById('editPlaceForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const formData = new FormData(this);
    const submitBtn = document.getElementById('submitBtn');

    const curtains = collectCurtainsData();

    const placeData = {
        name: formData.get('churchName'),
        district: formData.get('district'),
        notes: formData.get('notes') || '',
        curtains: JSON.stringify(curtains)
    };

    setButtonLoading(submitBtn, true);

    try {
        const response = await fetch(`/api/places/${placeId}`, {
            method: 'PUT',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${token}`
            },
            body: JSON.stringify(placeData)
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم تحديث بيانات المكان بنجاح!' : 'Place updated successfully!',
                currentLang === 'ar' ? 'نجح' : 'Success'
            );
            setTimeout(() => {
                window.location.href = '/places';
            }, 1500);
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحديث البيانات' : 'Error updating place'));
            setButtonLoading(submitBtn, false);
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ، حاول مرة أخرى' : 'An error occurred, please try again');
        setButtonLoading(submitBtn, false);
    }
});

// Load place data when page loads
document.addEventListener('DOMContentLoaded', loadPlaceData);
