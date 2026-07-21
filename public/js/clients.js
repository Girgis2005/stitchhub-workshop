// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

let allClients = [];

// Rank translations
const rankNames = {
    'shamas': { ar: 'شماس', en: 'Deacon' },
    'kahen': { ar: 'كاهن', en: 'Priest' },
    'osgof': { ar: 'أسقف', en: 'Bishop' }
};

// Load clients
async function loadClients() {
    try {
        const response = await fetch('/api/clients', {
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            allClients = data.clients;
            displayClients(allClients);
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل العملاء' : 'Error loading clients'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }

    document.getElementById('loadingState').style.display = 'none';
}

// Display clients
function displayClients(clients) {
    const grid = document.getElementById('clientsGrid');
    const noClientsState = document.getElementById('noClientsState');

    if (clients.length === 0) {
        grid.style.display = 'none';
        noClientsState.style.display = 'block';
        return;
    }

    grid.style.display = 'flex';
    noClientsState.style.display = 'none';

    grid.innerHTML = clients.map(client => {
        return `
            <div class="client-row" onclick="viewClient(${client.id})">
                <span class="client-row-name">${escapeHtml(client.name)}</span>
                <span class="client-row-arrow">›</span>
            </div>
        `;
    }).join('');
}

// Search clients
function searchClients() {
    const searchTerm = document.getElementById('searchInput').value.toLowerCase();

    const filtered = allClients.filter(client => {
        return client.name.toLowerCase().includes(searchTerm) ||
               client.phone.toLowerCase().includes(searchTerm) ||
               (client.church_name && client.church_name.toLowerCase().includes(searchTerm)) ||
               (client.district && client.district.toLowerCase().includes(searchTerm));
    });

    displayClients(filtered);
}

// Measurement labels
const measurementLabels = {
    height: { ar: 'الطول', en: 'Height' },
    width: { ar: 'العرض', en: 'Width' },
    chest_upper: { ar: 'دوران الصدر العلوي', en: 'Upper Chest' },
    chest_lower: { ar: 'دوران الصدر السفلي', en: 'Lower Chest' },
    sleeve: { ar: 'طول الكم', en: 'Sleeve' },
    head: { ar: 'دوران الرأس', en: 'Head' },
    cap: { ar: 'مقاس الطاقية', en: 'Cap' }
};

// Measurement fields per rank
const rankMeasurementFields = {
    shamas: ['height', 'width', 'chest_upper', 'chest_lower', 'sleeve'],
    kahen: ['height', 'width', 'chest_upper', 'chest_lower', 'sleeve', 'head'],
    osgof: ['height', 'width', 'chest_upper', 'chest_lower', 'sleeve', 'cap']
};

// View client details - show modal
async function viewClient(clientId) {
    try {
        const response = await fetch(`/api/clients/${clientId}`, {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();
        if (!response.ok) {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل البيانات' : 'Error loading data'));
            return;
        }

        const client = data.client;
        const rankName = rankNames[client.rank] || { ar: client.rank, en: client.rank };

        // Get measurements (API already returns parsed object)
        let measurements = client.measurements || {};
        if (typeof measurements === 'string') {
            try { measurements = JSON.parse(measurements); } catch (e) { measurements = {}; }
        }

        const fields = rankMeasurementFields[client.rank] || [];
        const lang = currentLang || 'ar';

        const measurementsHtml = fields.length > 0 ? `
            <div class="detail-section">
                <div class="detail-section-title">${lang === 'ar' ? 'المقاسات' : 'Measurements'}</div>
                <div class="measurements-grid-view">
                    ${fields.map(field => {
                        const val = measurements[field];
                        const label = measurementLabels[field] || { ar: field, en: field };
                        return `
                            <div class="measurement-item">
                                <div class="measurement-label">${lang === 'ar' ? label.ar : label.en}</div>
                                <div class="measurement-value ${!val ? 'empty' : ''}">${val ? (lang === 'ar' ? val + ' سم' : val + ' cm') : (lang === 'ar' ? 'غير محدد' : 'N/A')}</div>
                            </div>
                        `;
                    }).join('')}
                </div>
            </div>
        ` : '';

        const modalHtml = `
            <div class="client-modal-overlay" onclick="if(event.target===this) closeClientModal()">
                <div class="client-modal">
                    <div class="client-modal-scroll">
                        <div class="client-modal-header">
                            <button class="client-modal-close-x" onclick="closeClientModal()">×</button>
                            <div class="client-modal-avatar">👤</div>
                            <div class="client-modal-name">${escapeHtml(client.name)}</div>
                            <span class="client-modal-rank">${lang === 'ar' ? rankName.ar : rankName.en}</span>
                        </div>
                        <div class="client-modal-body">
                            <div class="detail-section">
                                <div class="detail-section-title">${lang === 'ar' ? 'البيانات الأساسية' : 'Basic Info'}</div>
                                <div class="detail-row">
                                    <span class="detail-label">📞 ${lang === 'ar' ? 'التليفون' : 'Phone'}</span>
                                    <span class="detail-value">${escapeHtml(client.phone)}</span>
                                </div>
                                ${client.church_name ? `
                                <div class="detail-row">
                                    <span class="detail-label">⛪ ${lang === 'ar' ? 'الكنيسة' : 'Church'}</span>
                                    <span class="detail-value">${escapeHtml(client.church_name)}</span>
                                </div>` : ''}
                                ${client.district ? `
                                <div class="detail-row">
                                    <span class="detail-label">📍 ${lang === 'ar' ? 'المنطقة' : 'District'}</span>
                                    <span class="detail-value">${escapeHtml(client.district)}</span>
                                </div>` : ''}
                            </div>
                            ${measurementsHtml}
                        </div>
                    </div>
                    <div class="client-modal-actions">
                        <button class="btn-modal-edit" onclick="closeClientModal(); editClient(${client.id});">
                            ✏️ ${lang === 'ar' ? 'تعديل' : 'Edit'}
                        </button>
                        <button class="btn-modal-delete" onclick="closeClientModal(); deleteClient(${client.id}, '${escapeHtml(client.name)}');">
                            🗑️ ${lang === 'ar' ? 'حذف' : 'Delete'}
                        </button>
                        <button class="btn-modal-close" onclick="closeClientModal();">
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
        document.addEventListener('keydown', onClientModalKeyDown);

    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

function closeClientModal() {
    const overlay = document.querySelector('.client-modal-overlay');
    if (overlay) {
        overlay.remove();
        document.body.style.overflow = '';
        document.removeEventListener('keydown', onClientModalKeyDown);
    }
}

function onClientModalKeyDown(e) {
    if (e.key === 'Escape') closeClientModal();
}

// Edit client
function editClient(clientId) {
    window.location.href = `/edit-client/${clientId}`;
}

// Delete client
async function deleteClient(clientId, clientName) {
    const confirmMessage = currentLang === 'ar'
        ? `هل أنت متأكد من حذف العميل "${clientName}"؟`
        : `Are you sure you want to delete client "${clientName}"?`;

    if (!confirm(confirmMessage)) {
        return;
    }

    try {
        const response = await fetch(`/api/clients/${clientId}`, {
            method: 'DELETE',
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم حذف العميل بنجاح!' : 'Client deleted successfully!',
                currentLang === 'ar' ? 'تم الحذف' : 'Deleted'
            );
            loadClients(); // Reload the list
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في حذف العميل' : 'Error deleting client'));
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

// Load clients when page loads
document.addEventListener('DOMContentLoaded', loadClients);
