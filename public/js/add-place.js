// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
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

    // Re-apply language if needed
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

// Handle form submission
document.getElementById('addPlaceForm').addEventListener('submit', async function(e) {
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
        console.log('Sending place data:', placeData);

        const response = await fetch('/api/places', {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${token}`
            },
            body: JSON.stringify(placeData)
        });

        console.log('Response status:', response.status);

        const data = await response.json();
        console.log('Response data:', data);

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم إضافة المكان بنجاح!' : 'Place added successfully!',
                currentLang === 'ar' ? 'نجح' : 'Success'
            );
            setTimeout(() => {
                window.location.href = '/places';
            }, 1500);
        } else {
            console.error('Server error:', data);
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في إضافة المكان' : 'Error adding place'));
            setButtonLoading(submitBtn, false);
        }
    } catch (error) {
        console.error('Catch error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ، حاول مرة أخرى' : 'An error occurred, please try again');
        setButtonLoading(submitBtn, false);
    }
});
