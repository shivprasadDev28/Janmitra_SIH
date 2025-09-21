// Uses Firebase app, auth, and firestore initialized in firebase-config.js

// DOM Elements
const loginModal = document.getElementById('loginModal');
const dashboard = document.getElementById('dashboard');
const loginForm = document.getElementById('loginForm');
const navItems = document.querySelectorAll('.nav-item');
const contentSections = document.querySelectorAll('.content-section');

let issues = [];

// Initialize the application
document.addEventListener('DOMContentLoaded', function() {
    // Auth state is handled in firebase-config.js
    // Initialize map when map section is shown
    initializeMap();
    
    // Subscribe to Firestore
    subscribeIssues();
    
    // Setup event listeners
    setupEventListeners();
});

// Setup event listeners
function setupEventListeners() {
    // Login form submission
    loginForm.addEventListener('submit', handleLogin);
    
    // Navigation
    navItems.forEach(item => {
        item.addEventListener('click', (e) => {
            e.preventDefault();
            const section = item.dataset.section;
            showSection(section);
        });
    });
    
    // Filter functionality
    const statusFilter = document.getElementById('statusFilter');
    const categoryFilter = document.getElementById('categoryFilter');
    const departmentFilter = document.getElementById('departmentFilter');
    
    if (statusFilter) {
        statusFilter.addEventListener('change', filterIssues);
    }
    
    if (categoryFilter) {
        categoryFilter.addEventListener('change', filterIssues);
    }
    
    if (departmentFilter) {
        departmentFilter.addEventListener('change', filterIssues);
    }
}

// Handle login
async function handleLogin(e) {
    e.preventDefault();
    
    const email = document.getElementById('email').value;
    const password = document.getElementById('password').value;
    
    try {
        await auth.signInWithEmailAndPassword(email, password);
        showDashboard();
    } catch (error) {
        alert('Login failed: ' + error.message);
    }
}

// Show login modal
function showLoginModal() {
    loginModal.style.display = 'flex';
    dashboard.classList.add('hidden');
}

// Show dashboard
function showDashboard() {
    loginModal.style.display = 'none';
    dashboard.classList.remove('hidden');
}

// Show specific section
function showSection(sectionId) {
    // Update navigation
    navItems.forEach(item => {
        item.classList.remove('active');
        if (item.dataset.section === sectionId) {
            item.classList.add('active');
        }
    });
    
    // Show section
    contentSections.forEach(section => {
        section.classList.remove('active');
    });
    
    const targetSection = document.getElementById(sectionId);
    if (targetSection) {
        targetSection.classList.add('active');
        
        // Initialize map if map section is shown
        if (sectionId === 'map') {
            setTimeout(initializeMap, 100);
        }
    }
}

// Subscribe to issues in Firestore with real-time updates
function subscribeIssues() {
    const issuesGrid = document.querySelector('.issues-grid');
    if (!issuesGrid) return;

    // Real-time subscription to issues collection
    firestore.collection('issues').orderBy('createdAt', 'desc').onSnapshot((snap) => {
        issues = snap.docs.map(d => ({ id: d.id, ...d.data() }));
        
        // Update all UI components in real-time
        updateDashboardStats();
        renderAllLists();
        updateDepartmentStats();
        updateMapMarkers();
        
        // Show notification for new issues
        if (snap.docChanges().some(change => change.type === 'added')) {
            showNewIssueNotification();
        }
    }, (error) => {
        console.error('Error subscribing to issues:', error);
    });
}

// Create issue card
function createIssueCard(issue) {
    const card = document.createElement('div');
    card.className = 'card';
    card.innerHTML = `
        <div class="card-body">
            <div class="issue-item">
                <div class="issue-image">
                    <img src="${issue.image || 'https://via.placeholder.com/60x60/94A3B8/FFFFFF?text=I'}" alt="${issue.title}">
                </div>
                <div class="issue-details">
                    <h4>${issue.title}</h4>
                    <p>${issue.description || ''}</p>
                    <div class="issue-meta">
                        <span class="issue-location">
                            <i class="fas fa-map-marker-alt"></i> ${issue.address || issue.location || ''}
                        </span>
                        <span class="issue-time">${issue.createdAt?.toDate ? formatTimeAgo(issue.createdAt.toDate()) : ''}</span>
                    </div>
                </div>
                <div class="issue-status">
                    <span class="status-badge ${issue.status}">${(issue.status||'pending').replace('-', ' ')}</span>
                </div>
            </div>
            <div class="issue-actions" style="margin-top: 1rem; display: flex; gap: 0.5rem; flex-wrap: wrap;">
                <button class="btn btn-outline" onclick="openIssueModal('${issue.id}')">
                    <i class="fas fa-edit"></i> Manage
                </button>
                <button class="btn btn-outline" onclick="updateIssueStatus('${issue.id}', 'in-progress')">
                    <i class="fas fa-play"></i> Start
                </button>
                <button class="btn btn-primary" onclick="updateIssueStatus('${issue.id}', 'resolved')">
                    <i class="fas fa-check"></i> Resolve
                </button>
                <button class="btn" onclick="updateIssueStatus('${issue.id}', 'pending')">
                    <i class="fas fa-rotate-left"></i> Pending
                </button>
                ${issue.afterImageUrl ? `
                    <span style="background: #10b981; color: white; padding: 4px 8px; border-radius: 12px; font-size: 12px; display: flex; align-items: center; gap: 4px;">
                        <i class="fas fa-camera"></i> After Photo
                    </span>
                ` : ''}
            </div>
        </div>
    `;
    
    return card;
}

// Enhanced modal for issue details + status change + after photo upload
function openIssueModal(issueId) {
    const issue = issues.find(i => i.id === issueId);
    if (!issue) return;
    const overlay = document.createElement('div');
    overlay.style.position = 'fixed';
    overlay.style.inset = '0';
    overlay.style.background = 'rgba(0,0,0,0.4)';
    overlay.style.display = 'flex';
    overlay.style.alignItems = 'center';
    overlay.style.justifyContent = 'center';
    overlay.className = 'modal-overlay';
    overlay.innerHTML = `
        <div style="background:#fff; border-radius:12px; width:min(600px,90%); padding:20px; box-shadow:0 10px 30px rgba(0,0,0,.2); max-height:80vh; overflow-y:auto;">
          <h3 style="margin:0 0 8px 0;">${issue.title}</h3>
          <p style="margin:0 0 12px 0; color:#64748b;">${issue.description||''}</p>
          
          <!-- Before Photo -->
          ${issue.image ? `
            <div style="margin-bottom:16px;">
              <h4 style="margin:0 0 8px 0; color:#374151;">Before Photo (Reported by Citizen)</h4>
              <img src="${issue.image}" alt="Before photo" style="width:100%; max-width:300px; border-radius:8px; border:1px solid #e5e7eb;">
            </div>
          ` : ''}
          
          <!-- After Photo Section -->
          <div style="margin-bottom:16px;">
            <h4 style="margin:0 0 8px 0; color:#374151;">After Photo (Resolution Evidence)</h4>
            ${issue.afterImageUrl ? `
              <img src="${issue.afterImageUrl}" alt="After photo" style="width:100%; max-width:300px; border-radius:8px; border:1px solid #e5e7eb; margin-bottom:8px;">
            ` : `
              <p style="color:#6b7280; font-size:14px; margin:0 0 8px 0;">No after photo uploaded yet</p>
            `}
            <input type="file" id="afterPhotoInput_${issue.id}" accept="image/*" style="display:none;" onchange="uploadAfterPhoto('${issue.id}')">
            <button class="btn btn-outline" onclick="document.getElementById('afterPhotoInput_${issue.id}').click()">
              <i class="fas fa-upload"></i> ${issue.afterImageUrl ? 'Update After Photo' : 'Upload After Photo'}
            </button>
          </div>
          
          <div style="display:flex; gap:8px; flex-wrap:wrap; margin-bottom:16px;">
            <span class="status-badge ${issue.status}">${(issue.status||'pending').replace('-', ' ')}</span>
            <span class="status-badge">${issue.category||''}</span>
            <span class="status-badge">${issue.priority||''}</span>
          </div>
          <div style="display:flex; gap:8px;">
            <button class="btn" onclick="updateIssueStatus('${issue.id}','pending'); this.closest('.modal-overlay').remove()">Pending</button>
            <button class="btn btn-outline" onclick="updateIssueStatus('${issue.id}','in-progress'); this.closest('.modal-overlay').remove()">In Progress</button>
            <button class="btn btn-primary" onclick="updateIssueStatus('${issue.id}','resolved'); this.closest('.modal-overlay').remove()">Resolved</button>
            <div style="flex:1"></div>
            <button class="btn" onclick="this.closest('.modal-overlay').remove()">Close</button>
          </div>
        </div>
    `;
    document.body.appendChild(overlay);
}

// Update issue status
async function updateIssueStatus(issueId, newStatus) {
    try {
        await firestore.collection('issues').doc(issueId).set({
            status: newStatus,
            updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });
    } catch (e) {
        alert('Failed to update status: ' + e.message);
    }
}

// Upload after photo for issue resolution
async function uploadAfterPhoto(issueId) {
    const fileInput = document.getElementById(`afterPhotoInput_${issueId}`);
    const file = fileInput.files[0];
    
    if (!file) return;
    
    // Validate file type
    if (!file.type.startsWith('image/')) {
        alert('Please select an image file');
        return;
    }
    
    // Validate file size (max 5MB)
    if (file.size > 5 * 1024 * 1024) {
        alert('File size must be less than 5MB');
        return;
    }
    
    try {
        // Show loading state
        const button = fileInput.nextElementSibling;
        const originalText = button.innerHTML;
        button.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Uploading...';
        button.disabled = true;
        
        // Create storage reference
        const storageRef = firebase.storage().ref();
        const afterPhotoRef = storageRef.child(`after-photos/${issueId}_${Date.now()}.jpg`);
        
        // Upload file
        const snapshot = await afterPhotoRef.put(file);
        const downloadURL = await snapshot.ref.getDownloadURL();
        
        // Update issue document with after photo URL
        await firestore.collection('issues').doc(issueId).set({
            afterImageUrl: downloadURL,
            updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });
        
        // Show success message
        alert('After photo uploaded successfully!');
        
        // Refresh the modal to show the new photo
        const overlay = document.querySelector('.modal-overlay');
        if (overlay) {
            overlay.remove();
            openIssueModal(issueId);
        }
        
    } catch (error) {
        console.error('Error uploading after photo:', error);
        alert('Failed to upload after photo: ' + error.message);
        
        // Reset button state
        const button = fileInput.nextElementSibling;
        button.innerHTML = originalText;
        button.disabled = false;
    }
}

// Filter issues with department support
function filterIssues() {
    const statusFilter = document.getElementById('statusFilter').value;
    const categoryFilter = document.getElementById('categoryFilter').value;
    const departmentFilter = document.getElementById('departmentFilter').value;
    
    let filteredIssues = issues;
    
    if (statusFilter) {
        filteredIssues = filteredIssues.filter(issue => issue.status === statusFilter);
    }
    
    if (categoryFilter) {
        filteredIssues = filteredIssues.filter(issue => issue.category === categoryFilter);
    }
    
    if (departmentFilter) {
        filteredIssues = filteredIssues.filter(issue => 
            issue.department === departmentFilter || 
            issue.category === departmentFilter.toLowerCase().replace(' ', '-')
        );
    }
    
    const issuesGrid = document.querySelector('.issues-grid');
    if (!issuesGrid) return;
    
    issuesGrid.innerHTML = '';
    
    if (filteredIssues.length === 0) {
        issuesGrid.innerHTML = '<div class="card"><div class="card-body"><p style="text-align: center; color: #64748b; padding: 24px;">No issues found matching the selected filters</p></div></div>';
        return;
    }
    
    filteredIssues.forEach(issue => {
        const issueCard = createIssueCard(issue);
        issuesGrid.appendChild(issueCard);
    });
}

// Update statistics with real-time data
function updateDashboardStats() {
    const totalIssues = issues.length;
    const pendingIssues = issues.filter(issue => issue.status === 'pending').length;
    const resolvedIssues = issues.filter(issue => issue.status === 'resolved').length;
    const inProgressIssues = issues.filter(issue => issue.status === 'in-progress').length;

    const statCards = document.querySelectorAll('.stats-grid .stat-card .stat-content h3');
    if (statCards.length >= 4) {
        statCards[0].textContent = totalIssues;
        statCards[1].textContent = pendingIssues;
        statCards[2].textContent = resolvedIssues;
        statCards[3].textContent = inProgressIssues;
    }
    
    // Update stat change indicators
    updateStatChangeIndicators();
}

// Update department statistics
function updateDepartmentStats() {
    const departments = ['Public Works', 'Sanitation', 'Utilities', 'Traffic', 'Administration'];
    
    departments.forEach(dept => {
        const deptIssues = issues.filter(issue => 
            issue.category === dept.toLowerCase().replace(' ', '-') || 
            issue.department === dept
        );
        
        const deptCard = document.querySelector(`[onclick*="dept-${dept.toLowerCase().replace(' ', '-')}"]`);
        if (deptCard) {
            const statsContainer = deptCard.querySelector('.department-stats');
            if (statsContainer) {
                statsContainer.innerHTML = `
                    <div class="stat">Total: ${deptIssues.length}</div>
                    <div class="stat">Pending: ${deptIssues.filter(i => i.status === 'pending').length}</div>
                    <div class="stat">In Progress: ${deptIssues.filter(i => i.status === 'in-progress').length}</div>
                    <div class="stat">Resolved: ${deptIssues.filter(i => i.status === 'resolved').length}</div>
                `;
            }
        }
    });
}

// Show notification for new issues
function showNewIssueNotification() {
    const notificationCount = document.getElementById('notificationCount');
    const notificationsList = document.getElementById('notificationsList');
    
    if (notificationCount) {
        const currentCount = parseInt(notificationCount.textContent) || 0;
        notificationCount.textContent = currentCount + 1;
        notificationCount.style.display = 'inline-block';
    }
    
    if (notificationsList) {
        const newNotification = document.createElement('div');
        newNotification.className = 'notification-item';
        newNotification.innerHTML = `
            <div class="notification-icon"><i class="fas fa-exclamation-circle"></i></div>
            <div class="notification-content">
                <div class="notification-title">New Issue Reported</div>
                <div class="notification-time">Just now</div>
            </div>
        `;
        notificationsList.insertBefore(newNotification, notificationsList.firstChild);
    }
}

// Update stat change indicators
function updateStatChangeIndicators() {
    const statChanges = document.querySelectorAll('.stat-change');
    statChanges.forEach((change, index) => {
        const currentValue = parseInt(change.closest('.stat-card').querySelector('h3').textContent);
        const previousValue = parseInt(change.dataset.previousValue) || 0;
        
        if (currentValue > previousValue) {
            change.textContent = `+${currentValue - previousValue} from last update`;
            change.className = 'stat-change positive';
        } else if (currentValue < previousValue) {
            change.textContent = `${currentValue - previousValue} from last update`;
            change.className = 'stat-change negative';
        } else {
            change.textContent = 'No change';
            change.className = 'stat-change';
        }
        
        change.dataset.previousValue = currentValue;
    });
}

function renderAllLists() {
    updateDashboardStats();

    // All Issues grid (with optional filters)
    filterIssues();

    // Total
    renderSimpleList('issues-total', issues);
    // Pending
    renderSimpleList('issues-pending', issues.filter(i => i.status === 'pending'));
    // Resolved
    renderSimpleList('issues-resolved', issues.filter(i => i.status === 'resolved'));
    // In Progress
    renderSimpleList('issues-in-progress', issues.filter(i => i.status === 'in-progress'));
    // Recent (exclude resolved per requirement)
    const recentNonResolved = issues.filter(i => i.status !== 'resolved').slice(0, 20);
    renderSimpleList('issues-recent-all', recentNonResolved);
    
    // Department-specific issues
    renderDepartmentIssues();
}

// Render department-specific issues
function renderDepartmentIssues() {
    const departments = [
        { id: 'dept-public-works', category: 'infrastructure', name: 'Public Works' },
        { id: 'dept-sanitation', category: 'sanitation', name: 'Sanitation' },
        { id: 'dept-utilities', category: 'utilities', name: 'Utilities' },
        { id: 'dept-traffic', category: 'traffic', name: 'Traffic' },
        { id: 'dept-administration', category: 'administration', name: 'Administration' }
    ];
    
    departments.forEach(dept => {
        const deptIssues = issues.filter(issue => 
            issue.category === dept.category || 
            issue.department === dept.name
        );
        renderSimpleList(dept.id, deptIssues);
    });
}

function renderSimpleList(sectionId, list) {
    const section = document.querySelector(`#${sectionId} .card .card-body`);
    if (!section) return;
    if (!list || list.length === 0) {
        section.innerHTML = '<p style="text-align: center; color: #64748b; padding: 24px;">No issues yet</p>';
        return;
    }
    section.innerHTML = '';
    list.forEach(issue => section.appendChild(createIssueCard(issue)));
}

// Format time ago
function formatTimeAgo(date) {
    const now = new Date();
    const diffInHours = Math.floor((now - date) / (1000 * 60 * 60));
    
    if (diffInHours < 1) {
        return 'Just now';
    } else if (diffInHours < 24) {
        return `${diffInHours} hour${diffInHours > 1 ? 's' : ''} ago`;
    } else {
        const diffInDays = Math.floor(diffInHours / 24);
        return `${diffInDays} day${diffInDays > 1 ? 's' : ''} ago`;
    }
}

// Initialize map
let map;

function initializeMap() {
    const mapElement = document.getElementById('map');
    if (!mapElement || mapElement.hasChildNodes()) return;
    
    // Initialize Leaflet map centered on Ranchi
    map = L.map('map').setView([23.3441, 85.3096], 12);
    
    // Add OpenStreetMap tiles
    L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
        attribution: ' OpenStreetMap contributors'
    }).addTo(map);
    
    // Add markers for issues
    updateMapMarkers();
}

// Update map markers with current issues
function updateMapMarkers() {
    if (!map) return;
    
    // Clear existing markers
    map.eachLayer((layer) => {
        if (layer instanceof L.Marker) {
            map.removeLayer(layer);
        }
    });
    
    // Add markers for issues
    issues.forEach(issue => {
        // Generate random coordinates around Ranchi for demo
        const lat = issue.latitude || 23.3441 + (Math.random() - 0.5) * 0.1;
        const lng = issue.longitude || 85.3096 + (Math.random() - 0.5) * 0.1;
        
        const marker = L.marker([lat, lng]).addTo(map);
        
        // Determine marker color based on status
        let markerColor = '#ef4444'; // red for pending
        if (issue.status === 'in-progress') markerColor = '#f59e0b'; // yellow
        if (issue.status === 'resolved') markerColor = '#10b981'; // green
        
        marker.setIcon(L.divIcon({
            className: 'custom-marker',
            html: `<div style="background-color: ${markerColor}; width: 20px; height: 20px; border-radius: 50%; border: 2px solid white; box-shadow: 0 2px 4px rgba(0,0,0,0.3);"></div>`,
            iconSize: [20, 20],
            iconAnchor: [10, 10]
        }));
        
        marker.bindPopup(`
            <div style="min-width: 200px;">
                <h4 style="margin: 0 0 8px 0; color: #1e293b;">${issue.title}</h4>
                <p style="margin: 0 0 8px 0; color: #64748b; font-size: 14px;">${issue.description||''}</p>
                <div style="display: flex; justify-content: space-between; align-items: center;">
                    <span style="background: ${markerColor}; color: white; padding: 4px 8px; border-radius: 12px; font-size: 12px; font-weight: 500;">
                        ${(issue.status||'pending').replace('-', ' ').toUpperCase()}
                    </span>
                    <span style="color: #64748b; font-size: 12px;">${issue.createdAt?.toDate ? formatTimeAgo(issue.createdAt.toDate()) : ''}</span>
                </div>
            </div>
        `);
    });
}

// Demo login credentials (for testing)
// Email: admin@civicconnect.com
// Password: admin123

// Add some demo functionality
document.addEventListener('DOMContentLoaded', function() {
    // Add demo login button for testing
    const loginForm = document.getElementById('loginForm');
    if (loginForm) {
        const demoButton = document.createElement('button');
        demoButton.type = 'button';
        demoButton.className = 'btn btn-outline';
        demoButton.style.marginTop = '1rem';
        demoButton.innerHTML = '<i class="fas fa-user-secret"></i> Demo Login';
        demoButton.onclick = function() {
            document.getElementById('email').value = 'admin@civicconnect.com';
            document.getElementById('password').value = 'admin123';
        };
        loginForm.appendChild(demoButton);
    }
});
