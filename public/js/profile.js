const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

let currentShopName = '';

// Load user profile
async function loadProfile() {
    try {
        const [profileRes, statsRes] = await Promise.all([
            fetch('/api/profile', { headers: { 'Authorization': `Bearer ${token}` } }),
            fetch('/api/stats', { headers: { 'Authorization': `Bearer ${token}` } })
        ]);

        if (profileRes.ok) {
            const data = await profileRes.json();
            const user = data.user;

            document.getElementById('profileName').textContent = user.username || (currentLang === 'ar' ? 'مستخدم' : 'User');
            document.getElementById('profileEmail').textContent = user.email_or_phone;
            document.getElementById('username').textContent = user.username || (currentLang === 'ar' ? 'غير محدد' : 'Not specified');
            document.getElementById('userEmail').textContent = user.email_or_phone;
            document.getElementById('createdAt').textContent = new Date(user.created_at).toLocaleDateString(currentLang === 'ar' ? 'ar-EG' : 'en-US');
            document.getElementById('lastLogin').textContent = user.last_login
                ? new Date(user.last_login).toLocaleString(currentLang === 'ar' ? 'ar-EG' : 'en-US')
                : (currentLang === 'ar' ? 'لم يتم التسجيل بعد' : 'Not logged in yet');

            // Shop cover
            if (user.shop_cover) {
                const coverEl = document.getElementById('profileCover');
                const img = document.createElement('img');
                img.src = user.shop_cover;
                coverEl.insertBefore(img, coverEl.firstChild);
            }

            // Shop logo
            if (user.shop_logo) {
                const avatarEl = document.getElementById('profileAvatar');
                avatarEl.querySelector('div:last-of-type').style.display = 'block';
                const img = document.createElement('img');
                img.src = user.shop_logo;
                img.style.cssText = 'width: 100%; height: 100%; border-radius: 50%; object-fit: cover; position: absolute; top: 0; left: 0;';
                avatarEl.insertBefore(img, avatarEl.firstChild);
            }

            // Shop name
            currentShopName = user.shop_name || '';
            const shopEl = document.getElementById('shopName');
            const profileShopEl = document.getElementById('profileShop');
            if (currentShopName) {
                shopEl.textContent = currentShopName;
                profileShopEl.textContent = currentShopName;
                profileShopEl.style.display = 'block';
            } else {
                shopEl.textContent = currentLang === 'ar' ? 'اضغط لإضافة' : 'Tap to add';
                shopEl.style.color = '#94a3b8';
                profileShopEl.style.display = 'none';
            }
        } else {
            toast.error(currentLang === 'ar' ? 'خطأ في تحميل البيانات' : 'Error loading profile');
            setTimeout(() => { window.location.href = '/login'; }, 1500);
        }

        if (statsRes.ok) {
            const statsData = await statsRes.json();
            const stats = statsData.stats;
            document.getElementById('statClients').textContent = stats.clients;
            document.getElementById('statPlaces').textContent = stats.places;
            document.getElementById('statProducts').textContent = stats.products;
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

// Edit shop name modal
function openEditShop() {
    const lang = currentLang || 'ar';
    const overlay = document.createElement('div');
    overlay.className = 'edit-shop-overlay';
    overlay.onclick = function(e) { if (e.target === this) this.remove(); };
    overlay.innerHTML = `
        <div class="edit-shop-modal">
            <h3>${lang === 'ar' ? 'اسم المكان' : 'Shop Name'}</h3>
            <input type="text" id="shopNameInput" value="${currentShopName}"
                placeholder="${lang === 'ar' ? 'ادخل اسم المكان...' : 'Enter shop name...'}" autofocus>
            <div class="edit-shop-btns">
                <button class="btn-save" onclick="saveShopName()">${lang === 'ar' ? 'حفظ' : 'Save'}</button>
                <button class="btn-cancel" onclick="this.closest('.edit-shop-overlay').remove()">${lang === 'ar' ? 'إلغاء' : 'Cancel'}</button>
            </div>
        </div>
    `;
    document.body.appendChild(overlay);

    // Focus input
    setTimeout(() => document.getElementById('shopNameInput').focus(), 100);

    // Enter to save
    document.getElementById('shopNameInput').addEventListener('keydown', (e) => {
        if (e.key === 'Enter') saveShopName();
        if (e.key === 'Escape') overlay.remove();
    });
}

async function saveShopName() {
    const input = document.getElementById('shopNameInput');
    const newName = input.value.trim();

    try {
        const response = await fetch('/api/profile', {
            method: 'PUT',
            headers: {
                'Authorization': `Bearer ${token}`,
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({ shop_name: newName })
        });

        if (response.ok) {
            currentShopName = newName;
            const shopEl = document.getElementById('shopName');
            const profileShopEl = document.getElementById('profileShop');

            if (newName) {
                shopEl.textContent = newName;
                shopEl.style.color = '';
                profileShopEl.textContent = newName;
                profileShopEl.style.display = 'block';
            } else {
                shopEl.textContent = currentLang === 'ar' ? 'اضغط لإضافة' : 'Tap to add';
                shopEl.style.color = '#94a3b8';
                profileShopEl.style.display = 'none';
            }

            document.querySelector('.edit-shop-overlay').remove();
            toast.success(currentLang === 'ar' ? 'تم الحفظ بنجاح' : 'Saved successfully');
        } else {
            toast.error(currentLang === 'ar' ? 'خطأ في الحفظ' : 'Error saving');
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

// Upload shop cover
async function uploadCover(input) {
    const file = input.files[0];
    if (!file) return;

    const reader = new FileReader();
    reader.onload = async function(e) {
        const img = new Image();
        img.onload = async function() {
            const canvas = document.createElement('canvas');
            const maxW = 1200;
            let w = img.width, h = img.height;
            if (w > maxW) { h = (h / w) * maxW; w = maxW; }
            canvas.width = w;
            canvas.height = h;
            canvas.getContext('2d').drawImage(img, 0, 0, w, h);
            const base64 = canvas.toDataURL('image/jpeg', 0.85);

            try {
                const response = await fetch('/api/profile', {
                    method: 'PUT',
                    headers: {
                        'Authorization': `Bearer ${token}`,
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({ shop_cover: base64 })
                });

                if (response.ok) {
                    const coverEl = document.getElementById('profileCover');
                    const oldImg = coverEl.querySelector('img');
                    if (oldImg) oldImg.remove();
                    const newImg = document.createElement('img');
                    newImg.src = base64;
                    coverEl.insertBefore(newImg, coverEl.firstChild);
                    toast.success(currentLang === 'ar' ? 'تم تحديث الغلاف' : 'Cover updated');
                } else {
                    toast.error(currentLang === 'ar' ? 'خطأ في الحفظ' : 'Error saving');
                }
            } catch (error) {
                console.error('Error:', error);
                toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
            }
        };
        img.src = e.target.result;
    };
    reader.readAsDataURL(file);
}

// Upload shop logo
async function uploadLogo(input) {
    const file = input.files[0];
    if (!file) return;

    // Compress and convert to base64
    const reader = new FileReader();
    reader.onload = async function(e) {
        const img = new Image();
        img.onload = async function() {
            const canvas = document.createElement('canvas');
            const maxSize = 500;
            let w = img.width, h = img.height;
            if (w > h) { h = (h / w) * maxSize; w = maxSize; }
            else { w = (w / h) * maxSize; h = maxSize; }
            canvas.width = w;
            canvas.height = h;
            canvas.getContext('2d').drawImage(img, 0, 0, w, h);
            const base64 = canvas.toDataURL('image/png');

            try {
                const response = await fetch('/api/profile', {
                    method: 'PUT',
                    headers: {
                        'Authorization': `Bearer ${token}`,
                        'Content-Type': 'application/json'
                    },
                    body: JSON.stringify({ shop_logo: base64 })
                });

                if (response.ok) {
                    const avatarEl = document.getElementById('profileAvatar');
                    // Remove old img if exists
                    const oldImg = avatarEl.querySelector('img');
                    if (oldImg) oldImg.remove();
                    const newImg = document.createElement('img');
                    newImg.src = base64;
                    newImg.style.cssText = 'width: 100%; height: 100%; border-radius: 50%; object-fit: cover; position: absolute; top: 0; left: 0;';
                    avatarEl.insertBefore(newImg, avatarEl.firstChild);
                    toast.success(currentLang === 'ar' ? 'تم تحديث الصورة' : 'Logo updated');
                } else {
                    toast.error(currentLang === 'ar' ? 'خطأ في الحفظ' : 'Error saving');
                }
            } catch (error) {
                console.error('Error:', error);
                toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
            }
        };
        img.src = e.target.result;
    };
    reader.readAsDataURL(file);
}

function logout() {
    localStorage.removeItem('token');
    toast.success(
        currentLang === 'ar' ? 'تم تسجيل الخروج بنجاح' : 'Logged out successfully',
        currentLang === 'ar' ? 'وداعاً' : 'Goodbye'
    );
    setTimeout(() => {
        window.location.href = '/login';
    }, 1000);
}

// Load profile when page loads
document.addEventListener('DOMContentLoaded', loadProfile);
