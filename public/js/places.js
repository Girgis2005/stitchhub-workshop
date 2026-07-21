// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

let allPlaces = [];

// Load places
async function loadPlaces() {
    try {
        const response = await fetch('/api/places', {
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            allPlaces = data.places;
            displayPlaces(allPlaces);
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل الأماكن' : 'Error loading places'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }

    document.getElementById('loadingState').style.display = 'none';
}

// Display places as simple name list
function displayPlaces(places) {
    const grid = document.getElementById('placesGrid');
    const noPlacesState = document.getElementById('noPlacesState');

    if (places.length === 0) {
        grid.style.display = 'none';
        noPlacesState.style.display = 'block';
        return;
    }

    grid.style.display = 'flex';
    noPlacesState.style.display = 'none';

    grid.innerHTML = places.map(place => {
        return `
            <div class="place-row" onclick="viewPlace(${place.id})">
                <span class="place-row-name">${escapeHtml(place.name)}</span>
                <span class="place-row-arrow">›</span>
            </div>
        `;
    }).join('');
}

// Search places
function searchPlaces() {
    const searchTerm = document.getElementById('searchInput').value.toLowerCase();

    const filtered = allPlaces.filter(place => {
        return place.name.toLowerCase().includes(searchTerm) ||
               place.district.toLowerCase().includes(searchTerm) ||
               (place.notes && place.notes.toLowerCase().includes(searchTerm));
    });

    displayPlaces(filtered);
}

// View place details - show modal
async function viewPlace(placeId) {
    try {
        const response = await fetch(`/api/places/${placeId}`, {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();
        if (!response.ok) {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل البيانات' : 'Error loading data'));
            return;
        }

        const place = data.place;
        const lang = currentLang || 'ar';

        const notesHtml = place.notes ? `
            <div class="detail-section">
                <div class="detail-section-title">${lang === 'ar' ? 'ملاحظات' : 'Notes'}</div>
                <div class="notes-text">${escapeHtml(place.notes)}</div>
            </div>
        ` : '';

        // Build curtains section
        let curtainsHtml = '';
        let curtains = place.curtains;
        if (typeof curtains === 'string') {
            try { curtains = JSON.parse(curtains); } catch(e) { curtains = []; }
        }
        if (curtains && Array.isArray(curtains) && curtains.length > 0) {
            let curtainRows = `
                <div class="detail-row">
                    <span class="detail-label">${lang === 'ar' ? 'عدد الستور' : 'Number of Curtains'}</span>
                    <span class="detail-value">${curtains.length}</span>
                </div>
            `;
            curtains.forEach((c, idx) => {
                const num = idx + 1;
                const label = lang === 'ar' ? `ستر ${num}` : `Curtain ${num}`;
                const widthLabel = lang === 'ar' ? 'العرض' : 'W';
                const heightLabel = lang === 'ar' ? 'الطول' : 'H';
                const curtainSizeLabel = lang === 'ar' ? 'مقاس القماش' : 'Fabric Size';
                const frameSizeLabel = lang === 'ar' ? 'مقاس فتحة الباب' : 'Door Opening Size';
                const unit = lang === 'ar' ? 'سم' : 'cm';
                curtainRows += `
                    <div class="detail-row">
                        <span class="detail-label">${label} - ${curtainSizeLabel}</span>
                        <span class="detail-value">${widthLabel} ${c.width || 0} ${unit} × ${heightLabel} ${c.height || 0} ${unit}</span>
                    </div>
                    <div class="detail-row">
                        <span class="detail-label">${label} - ${frameSizeLabel}</span>
                        <span class="detail-value">${widthLabel} ${c.frame_width || 0} ${unit} × ${heightLabel} ${c.frame_height || 0} ${unit}</span>
                    </div>
                `;
            });
            curtainsHtml = `
                <div class="detail-section">
                    <div class="detail-section-title">${lang === 'ar' ? 'الستور' : 'Curtains'}</div>
                    ${curtainRows}
                </div>
            `;
        }

        const modalHtml = `
            <div class="place-modal-overlay" onclick="if(event.target===this) closePlaceModal()">
                <div class="place-modal">
                    <div class="place-modal-scroll">
                        <div class="place-modal-header">
                            <button class="place-modal-close-x" onclick="closePlaceModal()">×</button>
                            <div class="place-modal-icon">📍</div>
                            <div class="place-modal-name">${escapeHtml(place.name)}</div>
                        </div>
                        <div class="place-modal-body">
                            <div class="detail-section">
                                <div class="detail-section-title">${lang === 'ar' ? 'البيانات الأساسية' : 'Basic Info'}</div>
                                <div class="detail-row">
                                    <span class="detail-label">📍 ${lang === 'ar' ? 'المنطقة' : 'District'}</span>
                                    <span class="detail-value">${escapeHtml(place.district)}</span>
                                </div>
                            </div>
                            ${curtainsHtml}
                            ${notesHtml}
                        </div>
                    </div>
                    <div class="place-modal-actions">
                        <button class="btn-modal-edit" onclick="closePlaceModal(); editPlace(${place.id});">
                            ✏️ ${lang === 'ar' ? 'تعديل' : 'Edit'}
                        </button>
                        <button class="btn-modal-delete" onclick="closePlaceModal(); deletePlace(${place.id}, '${escapeHtml(place.name)}');">
                            🗑️ ${lang === 'ar' ? 'حذف' : 'Delete'}
                        </button>
                        <button class="btn-modal-close" onclick="closePlaceModal();">
                            ${lang === 'ar' ? 'إغلاق' : 'Close'}
                        </button>
                    </div>
                </div>
            </div>
        `;

        const tempDiv = document.createElement('div');
        tempDiv.innerHTML = modalHtml;
        document.body.appendChild(tempDiv.firstElementChild);
        document.body.style.overflow = 'hidden';
        document.addEventListener('keydown', onPlaceModalKeyDown);

    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

function closePlaceModal() {
    const overlay = document.querySelector('.place-modal-overlay');
    if (overlay) {
        overlay.remove();
        document.body.style.overflow = '';
        document.removeEventListener('keydown', onPlaceModalKeyDown);
    }
}

function onPlaceModalKeyDown(e) {
    if (e.key === 'Escape') closePlaceModal();
}

// Edit place
function editPlace(placeId) {
    window.location.href = `/edit-place/${placeId}`;
}

// Delete place
async function deletePlace(placeId, placeName) {
    const confirmMessage = currentLang === 'ar'
        ? `هل أنت متأكد من حذف المكان "${placeName}"؟`
        : `Are you sure you want to delete place "${placeName}"?`;

    if (!confirm(confirmMessage)) {
        return;
    }

    try {
        const response = await fetch(`/api/places/${placeId}`, {
            method: 'DELETE',
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم حذف المكان بنجاح!' : 'Place deleted successfully!',
                currentLang === 'ar' ? 'تم الحذف' : 'Deleted'
            );
            loadPlaces();
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في حذف المكان' : 'Error deleting place'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

// Escape HTML
function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

// Load places when page loads
document.addEventListener('DOMContentLoaded', loadPlaces);
