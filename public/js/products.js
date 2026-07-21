// Check if user is logged in
const token = localStorage.getItem('token');
if (!token) {
    window.location.href = '/login';
}

let allProducts = [];
let allCategories = [];
let currentCategory = '';
let editingProductId = null;
let coverImageIndex = 0;

// Two types of images: existing (URLs from server) and new (File objects)
let existingImageUrls = [];
let newImageFiles = [];

// Load categories
async function loadCategories() {
    try {
        const response = await fetch('/api/categories', {
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            allCategories = data.categories;
            displayCategories();
            if (allCategories.length > 0 && !currentCategory) {
                currentCategory = allCategories[0].name;
            }
            await loadProducts();
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل الفئات' : 'Error loading categories'));
            document.getElementById('loadingState').style.display = 'none';
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
        document.getElementById('loadingState').style.display = 'none';
    }
}

// Display categories
function displayCategories() {
    const grid = document.getElementById('categoriesGrid');

    if (allCategories.length === 0) {
        grid.innerHTML = `
            <div style="grid-column: 1/-1; text-align: center; padding: 30px; color: var(--text-light);">
                <div style="font-size: 48px; margin-bottom: 15px;">📦</div>
                <p style="font-size: 15px; margin-bottom: 15px;">لا توجد فئات بعد</p>
                <button onclick="openAddCategoryModal()" class="btn-submit">➕ إضافة فئة جديدة</button>
            </div>
        `;
        document.getElementById('productsSection').style.display = 'none';
        return;
    }

    grid.innerHTML = allCategories.map((category, index) => `
        <div class="category-card ${currentCategory === category.name ? 'active' : (index === 0 && !currentCategory ? 'active' : '')}"
             onclick="selectCategory('${escapeHtml(category.name)}', this)">
            <div class="category-icon">${category.icon || '📦'}</div>
            <div class="category-name">${escapeHtml(category.name)}</div>
            <div class="category-count" id="count-${category.id}">0 منتج</div>
        </div>
    `).join('');
}

// Load products
async function loadProducts() {
    try {
        const response = await fetch('/api/products', {
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            allProducts = data.products;
            updateCategoryCounts();
            if (currentCategory) {
                document.getElementById('sectionTitle').textContent = currentCategory;
            }
            displayProducts(currentCategory);
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل المنتجات' : 'Error loading products'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }

    document.getElementById('loadingState').style.display = 'none';
    if (allCategories.length > 0) {
        document.getElementById('productsSection').style.display = 'block';
    }
}

// Update category counts
function updateCategoryCounts() {
    allCategories.forEach(category => {
        const count = allProducts.filter(p => p.category === category.name).length;
        const countEl = document.getElementById(`count-${category.id}`);
        if (countEl) {
            countEl.textContent = currentLang === 'ar' ? `${count} منتج` : `${count} products`;
        }
    });
}

// Select category
function selectCategory(category, element) {
    currentCategory = category;
    document.querySelectorAll('.category-card').forEach(card => {
        card.classList.remove('active');
    });
    element.classList.add('active');
    document.getElementById('sectionTitle').textContent = category;
    const searchInput = document.getElementById('productSearch');
    if (searchInput) searchInput.value = '';
    displayProducts(category);
}

// Search products
function searchProducts(query) {
    if (!query.trim()) {
        displayProducts(currentCategory);
        return;
    }

    const categoryProducts = allProducts.filter(p =>
        p.category === currentCategory &&
        p.name.toLowerCase().includes(query.toLowerCase())
    );

    const grid = document.getElementById('productsGrid');
    const noProductsState = document.getElementById('noProductsState');

    if (categoryProducts.length === 0) {
        grid.style.display = 'none';
        noProductsState.style.display = 'block';
        return;
    }

    grid.style.display = 'grid';
    noProductsState.style.display = 'none';
    grid.innerHTML = categoryProducts.map(product => buildProductCard(product)).join('');
}

// Build product card HTML
function buildProductCard(product) {
    let images = [];
    try {
        images = JSON.parse(product.image || '[]');
        if (!Array.isArray(images)) images = product.image ? [product.image] : [];
    } catch (e) {
        images = product.image ? [product.image] : [];
    }

    const coverIndex = product.cover_image_index || 0;

    let imageHtml = '<div class="product-image" style="display: flex; align-items: center; justify-content: center; font-size: 48px; color: #94a3b8;">📦</div>';
    if (images.length > 0 && images[coverIndex]) {
        imageHtml = `
            <div class="product-image">
                <img src="${images[coverIndex]}" alt="${escapeHtml(product.name)}">
                ${images.length > 1 ? `<div class="image-count-badge">${images.length} 📷</div>` : ''}
            </div>
        `;
    }

    return `
        <div class="product-card" onclick="viewProductDetails(${product.id})" style="cursor: pointer;">
            ${imageHtml}
            <div class="product-info">
                <div class="product-name">${escapeHtml(product.name)}</div>
                ${product.description ? `<div class="product-description" style="font-size: 11px; color: var(--text-light); margin-bottom: 8px;">${escapeHtml(product.description)}</div>` : ''}
            </div>
        </div>
    `;
}

// Display products
function displayProducts(category) {
    const grid = document.getElementById('productsGrid');
    const noProductsState = document.getElementById('noProductsState');
    const categoryProducts = allProducts.filter(p => p.category === category);

    if (categoryProducts.length === 0) {
        grid.style.display = 'none';
        noProductsState.style.display = 'block';
        return;
    }

    grid.style.display = 'grid';
    noProductsState.style.display = 'none';
    grid.innerHTML = categoryProducts.map(product => buildProductCard(product)).join('');
}

// Close menus when clicking outside
document.addEventListener('click', function(event) {
    if (!event.target.closest('.product-menu')) {
        document.querySelectorAll('.product-menu-dropdown').forEach(menu => {
            menu.classList.remove('active');
        });
    }
    if (!event.target.closest('.btn-add-product') && !event.target.closest('.add-menu-dropdown')) {
        closeAddMenu();
    }
});

// Toggle add menu
function toggleAddMenu() {
    if (allCategories.length === 0) {
        toast.info(currentLang === 'ar' ? 'يجب إضافة فئة أولاً!' : 'Please add a category first!');
        openAddCategoryModal();
        return;
    }
    const menu = document.getElementById('addMenu');
    menu.classList.toggle('active');
}

function closeAddMenu() {
    const menu = document.getElementById('addMenu');
    if (menu) menu.classList.remove('active');
}

// Open edit list modal
function openEditListModal() {
    const categoryProducts = allProducts.filter(p => p.category === currentCategory);

    if (categoryProducts.length === 0) {
        toast.info(currentLang === 'ar' ? 'لا توجد قوائم لتعديلها' : 'No galleries to edit');
        return;
    }

    const listHtml = `
        <div class="custom-confirm-overlay" onclick="if(event.target===this) this.remove()">
            <div style="background: white; padding: 30px; border-radius: 16px; max-width: 500px; width: 90%; max-height: 80vh; overflow-y: auto;">
                <h2 style="margin: 0 0 20px 0; text-align: center;">${currentLang === 'ar' ? 'اختر قائمة للتعديل' : 'Select Gallery to Edit'}</h2>
                <div style="display: flex; flex-direction: column; gap: 10px;">
                    ${categoryProducts.map(product => `
                        <button onclick="this.closest('.custom-confirm-overlay').remove(); editProduct(${product.id});" style="padding: 15px; background: #f8fafc; border: 2px solid #e2e8f0; border-radius: 10px; cursor: pointer; text-align: right; font-size: 15px; font-weight: 600; transition: all 0.3s ease;">
                            ${escapeHtml(product.name)}
                        </button>
                    `).join('')}
                </div>
                <button onclick="this.closest('.custom-confirm-overlay').remove()" style="margin-top: 20px; padding: 12px; background: #94a3b8; color: white; border: none; border-radius: 8px; width: 100%; cursor: pointer; font-size: 15px; font-weight: 600;">
                    ${currentLang === 'ar' ? 'إلغاء' : 'Cancel'}
                </button>
            </div>
        </div>
    `;

    const tempDiv = document.createElement('div');
    tempDiv.innerHTML = listHtml;
    document.body.appendChild(tempDiv.firstElementChild);
}

// ===== Gallery Viewer =====
let viewerCurrentIndex = 0;
let viewerImages = [];
let viewerProductId = null;
let touchStartX = 0;
let touchStartY = 0;
let touchDeltaX = 0;
let isSwiping = false;
let galleryZoomLevel = 3;
const zoomLevels = [
    { sm: 3, md: 4, lg: 6 },
    { sm: 4, md: 5, lg: 7 },
    { sm: 5, md: 6, lg: 8 },
    { sm: 5, md: 7, lg: 9 },
    { sm: 6, md: 8, lg: 10 },
    { sm: 7, md: 9, lg: 12 },
    { sm: 8, md: 10, lg: 14 },
];

function viewProductDetails(productId) {
    const product = allProducts.find(p => p.id === productId);
    if (!product) return;

    let images = [];
    try {
        images = JSON.parse(product.image || '[]');
        if (!Array.isArray(images)) images = product.image ? [product.image] : [];
    } catch (e) {
        images = product.image ? [product.image] : [];
    }

    if (images.length === 0) {
        toast.info(currentLang === 'ar' ? 'لا توجد صور لهذا المنتج' : 'No images for this product');
        return;
    }

    viewerImages = images;
    viewerProductId = productId;

    const gallery = document.createElement('div');
    gallery.className = 'gallery-overlay';
    gallery.id = 'galleryOverlay';
    gallery.onclick = function(e) { if (e.target === this) closeGallery(); };
    gallery.innerHTML = `
        <div class="gallery-container">
            <div class="gallery-header">
                <div>
                    <div class="gallery-title">${escapeHtml(product.name)}</div>
                    <div class="gallery-count">${images.length} ${currentLang === 'ar' ? 'صورة' : 'images'}</div>
                </div>
                <div class="gallery-header-actions">
                    <button class="gallery-action-btn" onclick="event.stopPropagation(); closeGallery(); editProduct(${product.id});" title="${currentLang === 'ar' ? 'تعديل' : 'Edit'}">✏️</button>
                    <button class="gallery-action-btn delete" onclick="event.stopPropagation(); confirmDeleteProduct(${product.id}, '${escapeHtml(product.name)}');" title="${currentLang === 'ar' ? 'حذف' : 'Delete'}">🗑️</button>
                    <button class="gallery-close-btn" onclick="closeGallery()">×</button>
                </div>
            </div>
            ${product.description ? `<div class="gallery-description">${escapeHtml(product.description)}</div>` : ''}
            <div class="gallery-zoom-controls">
                <button class="gallery-zoom-btn" onclick="event.stopPropagation(); galleryZoom(1)">−</button>
                <span class="gallery-zoom-label" id="zoomLabel"></span>
                <button class="gallery-zoom-btn" onclick="event.stopPropagation(); galleryZoom(-1)">+</button>
            </div>
            <div class="gallery-scroll">
                <div class="gallery-grid-view">
                    ${images.map((img, i) => `
                        <div class="gallery-grid-item" onclick="openFullViewer(${i})">
                            <img src="${img}" alt="${i + 1}" loading="lazy">
                        </div>
                    `).join('')}
                </div>
            </div>
        </div>
    `;

    document.body.appendChild(gallery);
    document.body.style.overflow = 'hidden';
    applyGalleryZoom();
    document.addEventListener('keydown', onGalleryKeyDown);
}

function closeGallery() {
    const gallery = document.getElementById('galleryOverlay');
    if (gallery) {
        gallery.remove();
        document.body.style.overflow = '';
        document.removeEventListener('keydown', onGalleryKeyDown);
    }
}

function onGalleryKeyDown(e) {
    if (e.key === 'Escape') closeGallery();
}

function applyGalleryZoom() {
    const level = zoomLevels[galleryZoomLevel];
    const grid = document.querySelector('.gallery-grid-view');
    if (grid) {
        grid.style.setProperty('--gallery-cols', level.sm);
        grid.style.setProperty('--gallery-cols-md', level.md);
        grid.style.setProperty('--gallery-cols-lg', level.lg);
    }
}

function galleryZoom(direction) {
    const newLevel = galleryZoomLevel + direction;
    if (newLevel >= 0 && newLevel < zoomLevels.length) {
        galleryZoomLevel = newLevel;
        applyGalleryZoom();
    }
}

// Fullscreen single image viewer
function openFullViewer(startIndex) {
    viewerCurrentIndex = startIndex;

    const viewer = document.createElement('div');
    viewer.className = 'image-viewer';
    viewer.id = 'imageViewer';
    viewer.innerHTML = `
        <div class="viewer-header">
            <div>
                <div class="viewer-counter" id="viewerCounter">${startIndex + 1} / ${viewerImages.length}</div>
            </div>
            <button class="viewer-close" onclick="closeImageViewer()">×</button>
        </div>
        <div class="viewer-body" id="viewerBody">
            <img class="viewer-image" id="viewerImage" src="${viewerImages[startIndex]}" alt="">
            ${viewerImages.length > 1 ? `
                <button class="viewer-nav prev" onclick="viewerNavigate(-1)">‹</button>
                <button class="viewer-nav next" onclick="viewerNavigate(1)">›</button>
            ` : ''}
        </div>
        ${viewerImages.length > 1 ? `
            <div class="viewer-dots" id="viewerDots">
                ${viewerImages.map((_, i) => `<div class="viewer-dot ${i === startIndex ? 'active' : ''}" onclick="viewerGoTo(${i})"></div>`).join('')}
            </div>
        ` : ''}
    `;

    document.body.appendChild(viewer);

    const viewerBody = document.getElementById('viewerBody');
    viewerBody.addEventListener('touchstart', onViewerTouchStart, { passive: true });
    viewerBody.addEventListener('touchmove', onViewerTouchMove, { passive: false });
    viewerBody.addEventListener('touchend', onViewerTouchEnd, { passive: true });
    document.addEventListener('keydown', onViewerKeyDown);
}

function closeImageViewer() {
    const viewer = document.getElementById('imageViewer');
    if (viewer) {
        viewer.remove();
        document.body.style.overflow = '';
        document.removeEventListener('keydown', onViewerKeyDown);
    }
}

function viewerNavigate(direction) {
    const newIndex = viewerCurrentIndex + direction;
    if (newIndex >= 0 && newIndex < viewerImages.length) {
        viewerGoTo(newIndex);
    }
}

function viewerGoTo(index) {
    viewerCurrentIndex = index;
    const img = document.getElementById('viewerImage');
    const counter = document.getElementById('viewerCounter');
    const dots = document.getElementById('viewerDots');

    if (img) {
        img.style.transform = 'scale(0.95)';
        img.style.opacity = '0.5';
        setTimeout(() => {
            img.src = viewerImages[index];
            img.style.transform = 'scale(1)';
            img.style.opacity = '1';
        }, 150);
    }
    if (counter) counter.textContent = `${index + 1} / ${viewerImages.length}`;
    if (dots) {
        dots.querySelectorAll('.viewer-dot').forEach((dot, i) => {
            dot.classList.toggle('active', i === index);
        });
    }
}

function onViewerTouchStart(e) {
    touchStartX = e.touches[0].clientX;
    touchStartY = e.touches[0].clientY;
    touchDeltaX = 0;
    isSwiping = false;
}

function onViewerTouchMove(e) {
    touchDeltaX = e.touches[0].clientX - touchStartX;
    const deltaY = Math.abs(e.touches[0].clientY - touchStartY);
    if (Math.abs(touchDeltaX) > deltaY && Math.abs(touchDeltaX) > 10) {
        isSwiping = true;
        e.preventDefault();
    }
}

function onViewerTouchEnd(e) {
    if (isSwiping && Math.abs(touchDeltaX) > 50) {
        if (touchDeltaX < 0) {
            viewerNavigate(1);
        } else {
            viewerNavigate(-1);
        }
    }
    isSwiping = false;
}

function onViewerKeyDown(e) {
    if (e.key === 'Escape') {
        closeImageViewer();
    } else if (e.key === 'ArrowLeft') {
        viewerNavigate(document.documentElement.dir === 'rtl' ? 1 : -1);
    } else if (e.key === 'ArrowRight') {
        viewerNavigate(document.documentElement.dir === 'rtl' ? -1 : 1);
    }
}

// ===== Delete Product =====
function confirmDeleteProduct(productId, productName) {
    const confirmHtml = `
        <div class="custom-confirm-overlay" onclick="if(event.target===this) this.remove()">
            <div style="background: white; padding: 30px; border-radius: 16px; max-width: 400px; width: 90%; text-align: center;">
                <div style="font-size: 48px; margin-bottom: 15px;">⚠️</div>
                <h3 style="margin: 0 0 10px 0; color: var(--text-dark);">تأكيد الحذف</h3>
                <p style="color: var(--text-light); margin-bottom: 20px;">هل أنت متأكد من حذف "${productName}"؟</p>
                <div style="display: flex; gap: 10px;">
                    <button onclick="this.closest('.custom-confirm-overlay').remove(); deleteProduct(${productId});" style="flex: 1; padding: 12px; background: #ef4444; color: white; border: none; border-radius: 8px; cursor: pointer; font-size: 15px; font-weight: 600;">
                        نعم، احذف
                    </button>
                    <button onclick="this.closest('.custom-confirm-overlay').remove()" style="flex: 1; padding: 12px; background: #94a3b8; color: white; border: none; border-radius: 8px; cursor: pointer; font-size: 15px; font-weight: 600;">
                        إلغاء
                    </button>
                </div>
            </div>
        </div>
    `;

    const tempDiv = document.createElement('div');
    tempDiv.innerHTML = confirmHtml;
    document.body.appendChild(tempDiv.firstElementChild);
}

async function deleteProduct(productId) {
    try {
        const response = await fetch(`/api/products/${productId}`, {
            method: 'DELETE',
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                currentLang === 'ar' ? 'تم حذف المنتج بنجاح!' : 'Product deleted successfully!',
                currentLang === 'ar' ? 'تم الحذف' : 'Deleted'
            );
            closeGallery();
            loadProducts();
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في حذف المنتج' : 'Error deleting product'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

// ===== Product Modal =====
function openAddProductModal() {
    if (allCategories.length === 0) {
        toast.info(currentLang === 'ar' ? 'يجب إضافة فئة أولاً!' : 'Please add a category first!');
        openAddCategoryModal();
        return;
    }

    editingProductId = null;
    existingImageUrls = [];
    newImageFiles = [];
    coverImageIndex = 0;
    document.getElementById('modalTitle').textContent = currentLang === 'ar' ? 'إضافة قائمة جديدة' : 'Add New Gallery';
    document.getElementById('productForm').reset();
    updateImagesGallery();
    hideProgress();
    document.getElementById('productModal').classList.add('active');
}

async function editProduct(productId) {
    editingProductId = productId;

    try {
        const response = await fetch(`/api/products/${productId}`, {
            headers: {
                'Authorization': `Bearer ${token}`
            }
        });

        const data = await response.json();

        if (response.ok) {
            const product = data.product;

            document.getElementById('modalTitle').textContent = currentLang === 'ar' ? 'تعديل القائمة' : 'Edit Gallery';
            document.getElementById('productName').value = product.name;
            document.getElementById('productDescription').value = product.description || '';

            // Load existing image URLs
            try {
                existingImageUrls = JSON.parse(product.image || '[]');
                if (!Array.isArray(existingImageUrls)) existingImageUrls = product.image ? [product.image] : [];
            } catch (e) {
                existingImageUrls = product.image ? [product.image] : [];
            }

            newImageFiles = [];
            coverImageIndex = product.cover_image_index || 0;
            if (coverImageIndex >= existingImageUrls.length) coverImageIndex = 0;

            updateImagesGallery();
            hideProgress();
            document.getElementById('productModal').classList.add('active');
        } else {
            toast.error(data.message || (currentLang === 'ar' ? 'خطأ في تحميل المنتج' : 'Error loading product'));
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
    }
}

function closeProductModal() {
    document.getElementById('productModal').classList.remove('active');
    editingProductId = null;
    existingImageUrls = [];
    newImageFiles = [];
    coverImageIndex = 0;
}

// Compress image on client side before upload (keeps great quality, much smaller size)
function compressImage(file, maxDimension = 1920, quality = 0.82) {
    return new Promise((resolve) => {
        // If file is already small (< 200KB), skip compression
        if (file.size < 200 * 1024) {
            resolve(file);
            return;
        }

        const img = new Image();
        const url = URL.createObjectURL(file);

        img.onload = () => {
            URL.revokeObjectURL(url);

            let { width, height } = img;

            // Only resize if larger than maxDimension
            if (width > maxDimension || height > maxDimension) {
                if (width > height) {
                    height = Math.round((height * maxDimension) / width);
                    width = maxDimension;
                } else {
                    width = Math.round((width * maxDimension) / height);
                    height = maxDimension;
                }
            }

            const canvas = document.createElement('canvas');
            canvas.width = width;
            canvas.height = height;
            const ctx = canvas.getContext('2d');
            ctx.drawImage(img, 0, 0, width, height);

            canvas.toBlob((blob) => {
                if (blob) {
                    const compressed = new File([blob], file.name, {
                        type: 'image/jpeg',
                        lastModified: Date.now()
                    });
                    resolve(compressed);
                } else {
                    resolve(file);
                }
            }, 'image/jpeg', quality);
        };

        img.onerror = () => {
            URL.revokeObjectURL(url);
            resolve(file); // fallback to original
        };

        img.src = url;
    });
}

// Handle image selection - store File objects
function handleImageSelect(input) {
    if (input.files && input.files.length > 0) {
        const files = Array.from(input.files);
        for (const file of files) {
            newImageFiles.push(file);
        }
        updateImagesGallery();
        input.value = '';
    }
}

// Get all previews (existing URLs + new file previews)
function getAllPreviews() {
    const previews = [];
    for (const url of existingImageUrls) {
        previews.push({ type: 'existing', src: url });
    }
    for (const file of newImageFiles) {
        previews.push({ type: 'new', src: URL.createObjectURL(file) });
    }
    return previews;
}

// Remove image
function removeImage(index) {
    const existingCount = existingImageUrls.length;

    if (index < existingCount) {
        existingImageUrls.splice(index, 1);
    } else {
        newImageFiles.splice(index - existingCount, 1);
    }

    // Fix cover image index
    const totalCount = existingImageUrls.length + newImageFiles.length;
    if (totalCount === 0) {
        coverImageIndex = 0;
    } else if (index < coverImageIndex) {
        coverImageIndex--;
    } else if (index === coverImageIndex) {
        coverImageIndex = 0;
    }

    updateImagesGallery();
}

// Set cover image
function setCoverImage(index) {
    coverImageIndex = index;
    updateImagesGallery();
}

// Update images gallery display
function updateImagesGallery() {
    const gallery = document.getElementById('imagesGallery');
    const previews = getAllPreviews();

    if (previews.length === 0) {
        gallery.innerHTML = '';
        return;
    }

    gallery.innerHTML = previews.map((preview, index) => `
        <div class="gallery-item ${index === coverImageIndex ? 'is-cover' : ''}">
            <img src="${preview.src}" alt="Image ${index + 1}">
            <button type="button" class="gallery-item-remove" onclick="removeImage(${index})">×</button>
            <button type="button" class="gallery-item-cover ${index === coverImageIndex ? 'active' : ''}" onclick="setCoverImage(${index})">
                ${index === coverImageIndex ? '★ غلاف' : '☆ غلاف'}
            </button>
        </div>
    `).join('');
}

// Progress bar helpers
function showProgress(percent, statusText) {
    const container = document.getElementById('uploadProgress');
    const bar = document.getElementById('uploadProgressBar');
    const text = document.getElementById('uploadProgressText');
    container.style.display = 'block';
    bar.style.width = percent + '%';
    text.textContent = statusText || (percent + '%');
}

function hideProgress() {
    const container = document.getElementById('uploadProgress');
    if (container) container.style.display = 'none';
}

// Handle product form submission - compress then upload in background
document.getElementById('productForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const name = document.getElementById('productName').value;
    const description = document.getElementById('productDescription').value;
    const isEditing = editingProductId;

    if (!name) return;

    // Save references before closing modal
    const filesToUpload = [...newImageFiles];
    const existingUrls = [...existingImageUrls];
    const coverIdx = coverImageIndex;
    const category = currentCategory;
    const editId = editingProductId;

    // Close modal immediately
    closeProductModal();

    // Show brief toast
    if (filesToUpload.length > 0) {
        toast.info(
            currentLang === 'ar'
                ? `جاري رفع ${filesToUpload.length} صورة في الخلفية...`
                : `Uploading ${filesToUpload.length} images in background...`
        );
    }

    // Compress images in background
    let compressedFiles = [];
    for (const file of filesToUpload) {
        const compressed = await compressImage(file);
        compressedFiles.push(compressed);
    }

    // Build form data
    const formData = new FormData();
    formData.append('name', name);
    formData.append('description', description || '');
    formData.append('category', category);
    formData.append('coverImageIndex', coverIdx);
    formData.append('existingImages', JSON.stringify(existingUrls));

    for (const file of compressedFiles) {
        formData.append('images', file);
    }

    const url = editId ? `/api/products/${editId}` : '/api/products';
    const method = editId ? 'PUT' : 'POST';

    // Upload silently in background
    const xhr = new XMLHttpRequest();

    xhr.addEventListener('load', function() {
        try {
            const data = JSON.parse(xhr.responseText);
            if (xhr.status >= 200 && xhr.status < 300 && data.success) {
                toast.success(
                    currentLang === 'ar'
                        ? (isEditing ? 'تم تحديث المنتج بنجاح!' : 'تم إضافة المنتج بنجاح!')
                        : (isEditing ? 'Product updated!' : 'Product added!'),
                    currentLang === 'ar' ? 'نجح' : 'Success'
                );
                loadProducts();
            } else {
                toast.error(data.message || (currentLang === 'ar' ? 'خطأ في حفظ المنتج' : 'Error saving product'));
            }
        } catch (err) {
            toast.error(currentLang === 'ar' ? 'حدث خطأ' : 'An error occurred');
        }
    });

    xhr.addEventListener('error', function() {
        toast.error(currentLang === 'ar' ? 'فشل رفع الصور، حاول مرة أخرى' : 'Upload failed, please try again');
    });

    xhr.open(method, url);
    xhr.setRequestHeader('Authorization', `Bearer ${token}`);
    xhr.send(formData);
});

// Escape HTML
function escapeHtml(text) {
    if (!text) return '';
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

// ===== Category Management =====
let editingCategoryId = null;

function openCategoryManagementModal() {
    const list = document.getElementById('categoriesList');
    if (allCategories.length === 0) {
        list.innerHTML = '<p style="text-align: center; color: var(--text-light); padding: 20px;">لا توجد فئات بعد</p>';
    } else {
        list.innerHTML = allCategories.map(category => `
            <div style="display: flex; gap: 10px; padding: 15px; background: #f8fafc; border-radius: 10px; align-items: center;">
                <div style="font-size: 32px;">${category.icon || '📦'}</div>
                <div style="flex: 1; font-weight: 600;">${escapeHtml(category.name)}</div>
                <button onclick="editCategory(${category.id})" style="padding: 8px 15px; background: #3b82f6; color: white; border: none; border-radius: 6px; cursor: pointer; font-size: 13px;">
                    ✏️ تعديل
                </button>
                <button onclick="deleteCategory(${category.id}, '${escapeHtml(category.name)}')" style="padding: 8px 15px; background: #ef4444; color: white; border: none; border-radius: 6px; cursor: pointer; font-size: 13px;">
                    🗑️ حذف
                </button>
            </div>
        `).join('');
    }
    document.getElementById('categoryManagementModal').classList.add('active');
}

function closeCategoryManagementModal() {
    document.getElementById('categoryManagementModal').classList.remove('active');
}

function openAddCategoryModal() {
    editingCategoryId = null;
    document.getElementById('categoryModalTitle').textContent = 'إضافة فئة جديدة';
    document.getElementById('categoryForm').reset();
    document.getElementById('categoryModal').classList.add('active');
}

function closeCategoryModal() {
    document.getElementById('categoryModal').classList.remove('active');
    editingCategoryId = null;
}

async function editCategory(categoryId) {
    editingCategoryId = categoryId;

    try {
        const response = await fetch(`/api/categories/${categoryId}`, {
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();

        if (response.ok) {
            const category = data.category;
            document.getElementById('categoryModalTitle').textContent = 'تعديل الفئة';
            document.getElementById('categoryName').value = category.name;
            document.getElementById('categoryIcon').value = category.icon || '';
            closeCategoryManagementModal();
            document.getElementById('categoryModal').classList.add('active');
        } else {
            toast.error(data.message || 'خطأ في تحميل الفئة');
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error('حدث خطأ');
    }
}

async function deleteCategory(categoryId, categoryName) {
    const confirmHtml = `
        <div class="custom-confirm-overlay" onclick="if(event.target===this) this.remove()">
            <div style="background: white; padding: 30px; border-radius: 16px; max-width: 400px; width: 90%; text-align: center;">
                <div style="font-size: 48px; margin-bottom: 15px;">⚠️</div>
                <h3 style="margin: 0 0 10px 0; color: var(--text-dark);">تأكيد الحذف</h3>
                <p style="color: var(--text-light); margin-bottom: 20px;">هل أنت متأكد من حذف الفئة "${categoryName}"؟</p>
                <div style="display: flex; gap: 10px;">
                    <button onclick="this.closest('.custom-confirm-overlay').remove(); performDeleteCategory(${categoryId});" style="flex: 1; padding: 12px; background: #ef4444; color: white; border: none; border-radius: 8px; cursor: pointer; font-size: 15px; font-weight: 600;">
                        نعم، احذف
                    </button>
                    <button onclick="this.closest('.custom-confirm-overlay').remove()" style="flex: 1; padding: 12px; background: #94a3b8; color: white; border: none; border-radius: 8px; cursor: pointer; font-size: 15px; font-weight: 600;">
                        إلغاء
                    </button>
                </div>
            </div>
        </div>
    `;

    const tempDiv = document.createElement('div');
    tempDiv.innerHTML = confirmHtml;
    document.body.appendChild(tempDiv.firstElementChild);
}

async function performDeleteCategory(categoryId) {
    try {
        const response = await fetch(`/api/categories/${categoryId}`, {
            method: 'DELETE',
            headers: { 'Authorization': `Bearer ${token}` }
        });

        const data = await response.json();

        if (response.ok) {
            toast.success('تم حذف الفئة بنجاح!');
            currentCategory = '';
            await loadCategories();
            closeCategoryManagementModal();
        } else {
            toast.error(data.message || 'خطأ في حذف الفئة');
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error('حدث خطأ');
    }
}

document.getElementById('categoryForm').addEventListener('submit', async function(e) {
    e.preventDefault();

    const formData = new FormData(this);
    const submitBtn = document.getElementById('submitCategoryBtn');

    const categoryData = {
        name: formData.get('categoryName'),
        icon: formData.get('categoryIcon') || '📦'
    };

    setButtonLoading(submitBtn, true);

    try {
        const url = editingCategoryId ? `/api/categories/${editingCategoryId}` : '/api/categories';
        const method = editingCategoryId ? 'PUT' : 'POST';

        const response = await fetch(url, {
            method: method,
            headers: {
                'Content-Type': 'application/json',
                'Authorization': `Bearer ${token}`
            },
            body: JSON.stringify(categoryData)
        });

        const data = await response.json();

        if (response.ok) {
            toast.success(
                editingCategoryId ? 'تم تحديث الفئة بنجاح!' : 'تم إضافة الفئة بنجاح!',
                'نجح'
            );
            closeCategoryModal();
            await loadCategories();
        } else {
            toast.error(data.message || 'خطأ في حفظ الفئة');
        }
    } catch (error) {
        console.error('Error:', error);
        toast.error('حدث خطأ، حاول مرة أخرى');
    }

    setButtonLoading(submitBtn, false);
});

// Load categories and products when page loads
document.addEventListener('DOMContentLoaded', loadCategories);
