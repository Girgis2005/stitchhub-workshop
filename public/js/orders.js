// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

let allOrders = [];
let allClients = [];
let allPlaces = [];
let editingOrderId = null;
let statusChangeOrderId = null;
let currentStatFilter = '';

// Status labels
const statusLabels = {
    'new': { ar: 'جديد', en: 'New' },
    'in_progress': { ar: 'قيد التنفيذ', en: 'In Progress' },
    'ready': { ar: 'جاهز', en: 'Ready' },
    'delivered': { ar: 'تم التسليم', en: 'Delivered' },
    'cancelled': { ar: 'ملغي', en: 'Cancelled' }
};

const priorityLabels = {
    'normal': { ar: 'عادي', en: 'Normal' },
    'high': { ar: 'عالي', en: 'High' },
    'urgent': { ar: 'عاجل', en: 'Urgent' }
};

// Load orders
async function loadOrders() {
    try {
        const response = await fetch('/api/orders', {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();

        if (response.ok) {
            allOrders = data.orders;
            applyFilters();
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل الطلبات' : 'Error loading orders'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }

    document.getElementById('loadingState').style.display = 'none';
}

// Load order stats
async function loadOrderStats() {
    try {
        const response = await fetch('/api/orders/stats/summary', {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();

        if (response.ok) {
            const stats = data.stats;
            document.getElementById('statAll').textContent = stats.total;
            document.getElementById('statNew').textContent = stats.new;
            document.getElementById('statInProgress').textContent = stats.in_progress;
            document.getElementById('statReady').textContent = stats.ready;
            document.getElementById('statDelivered').textContent = stats.delivered;
            document.getElementById('statOverdue').textContent = stats.overdue;
        }
    } catch (error) {
        console.error('Error loading stats:', error);
    }
}

// Load clients and places for dropdowns
async function loadClientsAndPlaces() {
    try {
        const [clientsRes, placesRes] = await Promise.all([
            fetch('/api/clients', { headers: { 'Authorization': `Bearer ${token}` } }),
            fetch('/api/places', { headers: { 'Authorization': `Bearer ${token}` } })
        ]);

        const clientsData = await clientsRes.json();
        const placesData = await placesRes.json();

        if (clientsRes.ok) allClients = clientsData.clients;
        if (placesRes.ok) allPlaces = placesData.places;
    } catch (error) {
        console.error('Error loading clients/places:', error);
    }
}

// Populate dropdowns
function populateDropdowns() {
    const clientSelect = document.getElementById('orderClient');
    const placeSelect = document.getElementById('orderPlace');

    const lang = currentLang || 'ar';

    // Keep first option, clear rest
    clientSelect.innerHTML = `<option value="" data-ar="-- بدون عميل --" data-en="-- No Client --">${lang === 'ar' ? '-- بدون عميل --' : '-- No Client --'}</option>`;
    placeSelect.innerHTML = `<option value="" data-ar="-- بدون مكان --" data-en="-- No Place --">${lang === 'ar' ? '-- بدون مكان --' : '-- No Place --'}</option>`;

    allClients.forEach(client => {
        clientSelect.innerHTML += `<option value="${client.id}">${escapeHtml(client.name)}</option>`;
    });

    allPlaces.forEach(place => {
        placeSelect.innerHTML += `<option value="${place.id}">${escapeHtml(place.name)}</option>`;
    });
}

// Filter by stat card click
function filterByStat(statFilter) {
    currentStatFilter = statFilter;

    // Update active stat
    document.querySelectorAll('.stats-bar .stat-item').forEach(item => item.classList.remove('active'));
    if (statFilter === '') {
        document.querySelector('.stat-all').classList.add('active');
    } else {
        const el = document.querySelector('.stat-' + statFilter);
        if (el) el.classList.add('active');
    }

    // Reset dropdown filters when using stat cards
    document.getElementById('statusFilter').value = statFilter === 'overdue' ? '' : statFilter;
    applyFilters();
}

// Apply all filters
function applyFilters() {
    const search = document.getElementById('searchInput').value.toLowerCase();
    const statusFilter = currentStatFilter === 'overdue' ? '' : (document.getElementById('statusFilter').value || currentStatFilter);
    const priorityFilter = document.getElementById('priorityFilter').value;

    let filtered = allOrders;

    if (search) {
        filtered = filtered.filter(o =>
            (o.description && o.description.toLowerCase().includes(search)) ||
            (o.notes && o.notes.toLowerCase().includes(search)) ||
            (o.client_name && o.client_name.toLowerCase().includes(search)) ||
            (o.place_name && o.place_name.toLowerCase().includes(search))
        );
    }

    if (statusFilter) {
        filtered = filtered.filter(o => o.status === statusFilter);
    }

    if (priorityFilter) {
        filtered = filtered.filter(o => o.priority === priorityFilter);
    }

    if (currentStatFilter === 'overdue') {
        const now = new Date();
        filtered = filtered.filter(o =>
            o.deadline && new Date(o.deadline) < now && o.status !== 'delivered' && o.status !== 'cancelled'
        );
    }

    displayOrders(filtered);
}

// Display orders
function displayOrders(orders) {
    const list = document.getElementById('ordersList');
    const noOrdersState = document.getElementById('noOrdersState');

    if (orders.length === 0) {
        list.style.display = 'none';
        noOrdersState.style.display = 'block';
        return;
    }

    list.style.display = 'flex';
    noOrdersState.style.display = 'none';

    const lang = currentLang || 'ar';

    list.innerHTML = orders.map(order => {
        const statusLabel = statusLabels[order.status] || { ar: order.status, en: order.status };
        const remaining = (order.price || 0) - (order.paid || 0);
        const deadlineInfo = formatDeadline(order.deadline, order.status);

        return `
            <div class="order-card" onclick="viewOrder(${order.id})">
                <div class="order-card-header">
                    <div class="order-card-badges">
                        <span class="status-badge ${order.status}">${lang === 'ar' ? statusLabel.ar : statusLabel.en}</span>
                        <span class="priority-dot ${order.priority}" title="${lang === 'ar' ? (priorityLabels[order.priority] || {}).ar : (priorityLabels[order.priority] || {}).en}"></span>
                    </div>
                    ${deadlineInfo.html}
                </div>
                <div class="order-description">${escapeHtml(order.description)}</div>
                <div class="order-meta">
                    ${order.client_name ? `<span>👤 ${escapeHtml(order.client_name)}</span>` : ''}
                    ${order.place_name ? `<span>📍 ${escapeHtml(order.place_name)}</span>` : ''}
                </div>
                ${(order.price > 0) ? `
                <div class="order-price-row">
                    <span class="price-total">${lang === 'ar' ? 'الإجمالي' : 'Total'}: ${order.price}</span>
                    <span class="price-paid">${lang === 'ar' ? 'مدفوع' : 'Paid'}: ${order.paid || 0}</span>
                    ${remaining > 0 ? `<span class="price-remaining">${lang === 'ar' ? 'متبقي' : 'Remaining'}: ${remaining}</span>` : ''}
                </div>` : ''}
            </div>
        `;
    }).join('');
}

// Format deadline with countdown
function formatDeadline(deadline, status) {
    if (!deadline) {
        return { html: `<span class="order-deadline deadline-none">${currentLang === 'ar' ? 'بدون موعد' : 'No deadline'}</span>` };
    }

    if (status === 'delivered' || status === 'cancelled') {
        const dateStr = new Date(deadline).toLocaleDateString(currentLang === 'ar' ? 'ar-EG' : 'en-US', { month: 'short', day: 'numeric' });
        return { html: `<span class="order-deadline deadline-none">${dateStr}</span>` };
    }

    const now = new Date();
    const deadlineDate = new Date(deadline);
    const diffMs = deadlineDate - now;
    const diffDays = Math.ceil(diffMs / (1000 * 60 * 60 * 24));

    let text = '';
    let cssClass = 'deadline-ok';

    if (diffDays < 0) {
        text = currentLang === 'ar' ? `متأخر ${Math.abs(diffDays)} يوم` : `${Math.abs(diffDays)}d overdue`;
        cssClass = 'deadline-overdue';
    } else if (diffDays === 0) {
        text = currentLang === 'ar' ? 'اليوم!' : 'Today!';
        cssClass = 'deadline-overdue';
    } else if (diffDays === 1) {
        text = currentLang === 'ar' ? 'غداً' : 'Tomorrow';
        cssClass = 'deadline-soon';
    } else if (diffDays <= 3) {
        text = currentLang === 'ar' ? `بعد ${diffDays} أيام` : `In ${diffDays} days`;
        cssClass = 'deadline-soon';
    } else {
        const dateStr = deadlineDate.toLocaleDateString(currentLang === 'ar' ? 'ar-EG' : 'en-US', { month: 'short', day: 'numeric' });
        text = dateStr;
        cssClass = 'deadline-ok';
    }

    return { html: `<span class="order-deadline ${cssClass}">📅 ${text}</span>` };
}

// View order details modal
async function viewOrder(orderId) {
    try {
        const response = await fetch(`/api/orders/${orderId}`, {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();
        if (!response.ok) {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل الطلب' : 'Error loading order'));
            return;
        }

        const order = data.order;
        const lang = currentLang || 'ar';
        const statusLabel = statusLabels[order.status] || { ar: order.status, en: order.status };
        const priorityLabel = priorityLabels[order.priority] || { ar: order.priority, en: order.priority };
        const remaining = (order.price || 0) - (order.paid || 0);
        const deadlineInfo = formatDeadline(order.deadline, order.status);

        const modalHtml = `
            <div class="order-modal-overlay" onclick="if(event.target===this) closeOrderDetailModal()">
                <div class="order-modal">
                    <div class="order-modal-scroll">
                        <div class="order-modal-header">
                            <button class="order-modal-close-x" onclick="closeOrderDetailModal()">×</button>
                            <div class="order-modal-icon">📋</div>
                            <div class="order-modal-title">${lang === 'ar' ? 'تفاصيل الطلب' : 'Order Details'}</div>
                            <div style="display: flex; gap: 6px; justify-content: center; margin-top: 8px;">
                                <span class="status-badge ${order.status}">${lang === 'ar' ? statusLabel.ar : statusLabel.en}</span>
                                <span class="status-badge" style="background: #f1f5f9; color: var(--text-dark);">${lang === 'ar' ? priorityLabel.ar : priorityLabel.en}</span>
                            </div>
                        </div>
                        <div class="order-modal-body">
                            <div class="detail-section">
                                <div class="detail-section-title">${lang === 'ar' ? 'الوصف' : 'Description'}</div>
                                <div class="notes-text">${escapeHtml(order.description)}</div>
                            </div>

                            <div class="detail-section">
                                <div class="detail-section-title">${lang === 'ar' ? 'التفاصيل' : 'Details'}</div>
                                ${order.client_name ? `
                                <div class="detail-row">
                                    <span class="detail-label">👤 ${lang === 'ar' ? 'العميل' : 'Client'}</span>
                                    <span class="detail-value">${escapeHtml(order.client_name)}</span>
                                </div>` : ''}
                                ${order.place_name ? `
                                <div class="detail-row">
                                    <span class="detail-label">📍 ${lang === 'ar' ? 'المكان' : 'Place'}</span>
                                    <span class="detail-value">${escapeHtml(order.place_name)}</span>
                                </div>` : ''}
                                <div class="detail-row">
                                    <span class="detail-label">📅 ${lang === 'ar' ? 'الموعد النهائي' : 'Deadline'}</span>
                                    <span class="detail-value">${deadlineInfo.html}</span>
                                </div>
                            </div>

                            ${(order.price > 0) ? `
                            <div class="detail-section">
                                <div class="detail-section-title">${lang === 'ar' ? 'المبلغ' : 'Payment'}</div>
                                <div class="detail-row">
                                    <span class="detail-label">${lang === 'ar' ? 'الإجمالي' : 'Total'}</span>
                                    <span class="detail-value">${order.price}</span>
                                </div>
                                <div class="detail-row">
                                    <span class="detail-label">${lang === 'ar' ? 'المدفوع' : 'Paid'}</span>
                                    <span class="detail-value" style="color: #10b981;">${order.paid || 0}</span>
                                </div>
                                <div class="detail-row">
                                    <span class="detail-label">${lang === 'ar' ? 'المتبقي' : 'Remaining'}</span>
                                    <span class="detail-value" style="color: ${remaining > 0 ? '#ef4444' : '#10b981'};">${remaining}</span>
                                </div>
                            </div>` : ''}

                            ${order.notes ? `
                            <div class="detail-section">
                                <div class="detail-section-title">${lang === 'ar' ? 'ملاحظات' : 'Notes'}</div>
                                <div class="notes-text">${escapeHtml(order.notes)}</div>
                            </div>` : ''}
                        </div>
                    </div>
                    <div class="order-modal-actions">
                        <button class="btn-modal-status" onclick="closeOrderDetailModal(); changeStatus(${order.id});">
                            🔄 ${lang === 'ar' ? 'الحالة' : 'Status'}
                        </button>
                        <button class="btn-modal-edit" onclick="closeOrderDetailModal(); openEditOrderModal(${order.id});">
                            ✏️ ${lang === 'ar' ? 'تعديل' : 'Edit'}
                        </button>
                        <button class="btn-modal-delete" onclick="closeOrderDetailModal(); deleteOrder(${order.id}, '${escapeHtml(order.description).substring(0, 30)}');">
                            🗑️ ${lang === 'ar' ? 'حذف' : 'Delete'}
                        </button>
                        <button class="btn-modal-close" onclick="closeOrderDetailModal();">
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
        document.addEventListener('keydown', onOrderDetailKeyDown);

    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

function closeOrderDetailModal() {
    const overlay = document.querySelector('.order-modal-overlay');
    if (overlay) {
        overlay.remove();
        document.body.style.overflow = '';
        document.removeEventListener('keydown', onOrderDetailKeyDown);
    }
}

function onOrderDetailKeyDown(e) {
    if (e.key === 'Escape') closeOrderDetailModal();
}

// Open Add Order Modal
function openAddOrderModal() {
    editingOrderId = null;
    const lang = currentLang || 'ar';
    document.getElementById('orderFormTitle').textContent = lang === 'ar' ? 'إضافة طلب جديد' : 'Add New Order';
    document.getElementById('orderForm').reset();
    document.getElementById('orderPrice').value = '0';
    document.getElementById('orderPaid').value = '0';
    populateDropdowns();
    document.getElementById('orderFormModal').classList.add('active');
}

// Open Edit Order Modal
async function openEditOrderModal(orderId) {
    editingOrderId = orderId;

    try {
        const response = await fetch(`/api/orders/${orderId}`, {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();

        if (response.ok) {
            const order = data.order;
            const lang = currentLang || 'ar';

            document.getElementById('orderFormTitle').textContent = lang === 'ar' ? 'تعديل الطلب' : 'Edit Order';
            document.getElementById('orderDescription').value = order.description || '';
            document.getElementById('orderPrice').value = order.price || 0;
            document.getElementById('orderPaid').value = order.paid || 0;
            document.getElementById('orderPriority').value = order.priority || 'normal';
            document.getElementById('orderDeadline').value = order.deadline ? order.deadline.split('T')[0] : '';
            document.getElementById('orderNotes').value = order.notes || '';

            populateDropdowns();
            document.getElementById('orderClient').value = order.client_id || '';
            document.getElementById('orderPlace').value = order.place_id || '';

            document.getElementById('orderFormModal').classList.add('active');
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل الطلب' : 'Error loading order'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

function closeOrderFormModal() {
    document.getElementById('orderFormModal').classList.remove('active');
    editingOrderId = null;
}

// Save order (form submit)
document.getElementById('orderForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const orderData = {
        description: document.getElementById('orderDescription').value,
        client_id: document.getElementById('orderClient').value || null,
        place_id: document.getElementById('orderPlace').value || null,
        price: parseFloat(document.getElementById('orderPrice').value) || 0,
        paid: parseFloat(document.getElementById('orderPaid').value) || 0,
        priority: document.getElementById('orderPriority').value,
        deadline: document.getElementById('orderDeadline').value || null,
        notes: document.getElementById('orderNotes').value || null,
        status: editingOrderId ? undefined : 'new'
    };

    // If editing, get current status
    if (editingOrderId) {
        const existing = allOrders.find(o => o.id === editingOrderId);
        if (existing) orderData.status = existing.status;
    }

    const submitBtn = document.getElementById('submitOrderBtn');
    if (typeof setButtonLoading === 'function') setButtonLoading(submitBtn, true);

    try {
        const url = editingOrderId ? `/api/orders/${editingOrderId}` : '/api/orders';
        const method = editingOrderId ? 'PUT' : 'POST';

        const response = await fetch(url, {
            method: method,
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${token}`
            },
            body: JSON.stringify(orderData)
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar'
                    ? (editingOrderId ? 'تم تحديث الطلب بنجاح!' : 'تم إضافة الطلب بنجاح!')
                    : (editingOrderId ? 'Order updated!' : 'Order added!'),
                currentLang === 'ar' ? 'نجح' : 'Success'
            );
            closeOrderFormModal();
            loadOrders();
            loadOrderStats();
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في حفظ الطلب' : 'Error saving order'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }

    if (typeof setButtonLoading === 'function') setButtonLoading(submitBtn, false);
});

// Delete order
function deleteOrder(orderId, description) {
    const lang = currentLang || 'ar';

    const confirmHtml = `
        <div class="order-modal-overlay" onclick="if(event.target===this) this.remove()">
            <div style="background: white; padding: 30px; border-radius: 16px; max-width: 400px; width: 90%; text-align: center; animation: modalSlideUp 0.3s ease;">
                <div style="font-size: 48px; margin-bottom: 15px;">⚠️</div>
                <h3 style="margin: 0 0 10px 0; color: var(--text-dark);">${lang === 'ar' ? 'تأكيد الحذف' : 'Confirm Delete'}</h3>
                <p style="color: var(--text-light); margin-bottom: 20px;">${lang === 'ar' ? `هل أنت متأكد من حذف "${description}"؟` : `Are you sure you want to delete "${description}"?`}</p>
                <div style="display: flex; gap: 10px;">
                    <button onclick="this.closest('.order-modal-overlay').remove(); performDeleteOrder(${orderId});" style="flex: 1; padding: 12px; background: #ef4444; color: white; border: none; border-radius: 8px; cursor: pointer; font-size: 15px; font-weight: 600;">
                        ${lang === 'ar' ? 'نعم، احذف' : 'Yes, Delete'}
                    </button>
                    <button onclick="this.closest('.order-modal-overlay').remove()" style="flex: 1; padding: 12px; background: #94a3b8; color: white; border: none; border-radius: 8px; cursor: pointer; font-size: 15px; font-weight: 600;">
                        ${lang === 'ar' ? 'إلغاء' : 'Cancel'}
                    </button>
                </div>
            </div>
        </div>
    `;

    const tempDiv = document.createElement('div');
    tempDiv.innerHTML = confirmHtml;
    document.body.appendChild(tempDiv.firstElementChild);
}

async function performDeleteOrder(orderId) {
    try {
        const response = await fetch(`/api/orders/${orderId}`, {
            method: 'DELETE',
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم حذف الطلب بنجاح!' : 'Order deleted successfully!',
                currentLang === 'ar' ? 'تم الحذف' : 'Deleted'
            );
            loadOrders();
            loadOrderStats();
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في حذف الطلب' : 'Error deleting order'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

// Change Status
function changeStatus(orderId) {
    statusChangeOrderId = orderId;
    const order = allOrders.find(o => o.id === orderId);

    // Highlight current status
    document.querySelectorAll('.status-btn').forEach(btn => btn.classList.remove('active'));
    if (order) {
        const activeBtn = document.querySelector(`.status-btn.${order.status}`);
        if (activeBtn) activeBtn.classList.add('active');
    }

    document.getElementById('statusModal').classList.add('active');
}

function closeStatusModal() {
    document.getElementById('statusModal').classList.remove('active');
    statusChangeOrderId = null;
}

async function updateStatus(newStatus) {
    if (!statusChangeOrderId) return;

    const order = allOrders.find(o => o.id === statusChangeOrderId);
    if (!order) return;

    try {
        const response = await fetch(`/api/orders/${statusChangeOrderId}`, {
            method: 'PUT',
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${token}`
            },
            body: JSON.stringify({
                ...order,
                status: newStatus
            })
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم تحديث الحالة!' : 'Status updated!',
                currentLang === 'ar' ? 'نجح' : 'Success'
            );
            closeStatusModal();
            loadOrders();
            loadOrderStats();
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحديث الحالة' : 'Error updating status'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

// Escape HTML
function escapeHtml(text) {
    if (!text) return '';
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

// Initialize
document.addEventListener('DOMContentLoaded', async function() {
    await loadClientsAndPlaces();
    loadOrders();
    loadOrderStats();
});
