// Firebase Configuration
// Replace these values with your actual Firebase project configuration
const firebaseConfig = {
  apiKey: "AIzaSyCLQNO8HTiYfCLE1UT1KoAfdUDndOE0icI",
  authDomain: "civicconnect-admin.firebaseapp.com",
  projectId: "civicconnect-admin",
  storageBucket: "civicconnect-admin.firebasestorage.app",
  messagingSenderId: "884446336076",
  appId: "1:884446336076:web:1bd2879df26e4c722710e9",
  measurementId: "G-D286RKBEHS"
};


// Initialize Firebase
firebase.initializeApp(firebaseConfig);
const auth = firebase.auth();
const db = firebase.firestore();

// Check for existing auth state on page load
document.addEventListener('DOMContentLoaded', () => {
  // This will trigger the onAuthStateChanged listener
  // which will handle redirecting to overview if user is logged in
});

// Elements
const profileModal = document.getElementById('profileModal');
const profileForm = document.getElementById('profileForm');
const headerUserNameEl = document.querySelector('.user-name');
const profileNameEl = document.getElementById('profileName');
const profileEmailEl = document.getElementById('profileEmail');
const profileDepartmentEl = document.getElementById('profileDepartment');
const profilePhoneEl = document.getElementById('profilePhone');
const loginErrorEl = document.getElementById('loginError');
const cityNameInput = document.getElementById('cityNameInput');
const departmentSelect = document.getElementById('departmentSelect');
const notificationsBtn = document.getElementById('notificationsBtn');
const notificationsDropdown = document.getElementById('notificationsDropdown');
const notificationsList = document.getElementById('notificationsList');
const notificationCount = document.getElementById('notificationCount');
const clearNotificationsBtn = document.getElementById('clearNotifications');

let notifications = [];

// Auth state
auth.onAuthStateChanged(async (user) => {
  if (user) {
    try {
      const profile = await ensureAdminProfile(user);
      if (profile) {
        renderProfile(profile, user);
        // Reflect department in Settings
        if (departmentSelect && profile.department) {
          departmentSelect.value = profile.department;
        }
      }
    } catch (e) {
      console.error('Profile setup error:', e);
    }
    // Always redirect to overview page when admin returns
    showDashboard();
    showSection('overview');
  } else {
    showLoginModal();
  }
});

// Handle login form submission
document.getElementById('loginForm').addEventListener('submit', async (e) => {
  e.preventDefault();
  
  const email = document.getElementById('email').value;
  const password = document.getElementById('password').value;
  
  try {
    if (loginErrorEl) { loginErrorEl.style.display = 'none'; loginErrorEl.textContent = ''; }
    await auth.signInWithEmailAndPassword(email, password);
  } catch (error) {
    console.error('Firebase auth error:', error);
    if (loginErrorEl) {
      loginErrorEl.textContent = 'Wrong username or password';
      loginErrorEl.style.display = 'block';
    }
  }
});

// Clear inline error when user types
const emailInput = document.getElementById('email');
const passwordInput = document.getElementById('password');
if (emailInput) {
  emailInput.addEventListener('input', () => {
    if (loginErrorEl) { loginErrorEl.style.display = 'none'; loginErrorEl.textContent = ''; }
  });
}
if (passwordInput) {
  passwordInput.addEventListener('input', () => {
    if (loginErrorEl) { loginErrorEl.style.display = 'none'; loginErrorEl.textContent = ''; }
  });
}

// Ensure admin profile exists; if not, prompt and save
async function ensureAdminProfile(user) {
  const docRef = db.collection('admins').doc(user.uid);
  const snap = await docRef.get();
  if (snap.exists) {
    const data = snap.data() || {};
    const hasRequired = data.name && data.department && data.phone;
    if (!hasRequired) {
      return await promptAndSaveProfile(user, docRef, data);
    } else {
      bindHeaderName(data.name);
      return data;
    }
  } else {
    return await promptAndSaveProfile(user, docRef, {});
  }
}

function bindHeaderName(name) {
  if (headerUserNameEl && name) {
    headerUserNameEl.textContent = name;
  }
}

function renderProfile(profile, user) {
  if (profileNameEl) profileNameEl.textContent = profile.name || '-';
  if (profileEmailEl) profileEmailEl.textContent = user && user.email ? user.email : (profile.email || '-');
  if (profileDepartmentEl) profileDepartmentEl.textContent = profile.department || '-';
  if (profilePhoneEl) profilePhoneEl.textContent = profile.phone || '-';
}

async function promptAndSaveProfile(user, docRef, existing) {
  return new Promise((resolve) => {
    if (!profileModal || !profileForm) {
      console.warn('Profile modal elements not found.');
      return resolve(existing);
    }

    const nameInput = document.getElementById('adminName');
    const deptSelect = document.getElementById('adminDepartment');
    const phoneInput = document.getElementById('adminPhone');

    // Always reset fields first so previous user's data isn't shown
    if (nameInput) nameInput.value = '';
    if (deptSelect) deptSelect.value = '';
    if (phoneInput) phoneInput.value = '';

    // Prefill only when existing profile has values
    if (existing) {
      if (existing.name && nameInput) nameInput.value = existing.name;
      if (existing.department && deptSelect) deptSelect.value = existing.department;
      if (existing.phone && phoneInput) phoneInput.value = existing.phone;
    }

    showProfileModal();

    if (!window._profileFormBound) {
      profileForm.addEventListener('submit', async (e) => {
        e.preventDefault();
        const name = nameInput ? nameInput.value.trim() : '';
        const department = deptSelect ? deptSelect.value : '';
        const phone = phoneInput ? phoneInput.value.trim() : '';

        if (!name || !department || !phone) {
          alert('Please fill all profile fields.');
          return;
        }

        try {
          // Ensure we have a fresh auth token so Firestore sees request.auth
          try {
            await auth.currentUser.getIdToken(true);
          } catch (_) {}

          console.log('[Profile] Saving admins/' + user.uid);
          const payload = {
            uid: user.uid,
            email: user.email || '',
            name,
            department,
            phone,
            updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
            createdAt: existing && existing.createdAt ? existing.createdAt : firebase.firestore.FieldValue.serverTimestamp(),
          };
          await docRef.set(payload, { merge: true });

          bindHeaderName(name);
          renderProfile(payload, user);
          hideProfileModal();
          resolve(payload);
        } catch (err) {
          console.error('Failed to save profile:', err);
          const msg = (err && (err.message || err.code)) ? String(err.message || err.code) : 'Unknown error';
          alert('Failed to save profile: ' + msg + '\nCheck Firestore rules for collection "admins".');
        }
      });
      window._profileFormBound = true;
    }
  });
}

function showProfileModal() {
  profileModal.style.display = 'flex';
}

function hideProfileModal() {
  profileModal.style.display = 'none';
}

// Show login modal
function showLoginModal() {
  document.getElementById('loginModal').style.display = 'flex';
  document.getElementById('dashboard').classList.add('hidden');
}

// Show dashboard
function showDashboard() {
  document.getElementById('loginModal').style.display = 'none';
  document.getElementById('dashboard').classList.remove('hidden');
  loadDashboardData();
  // Restore last viewed section if available; fallback to overview
  const last = localStorage.getItem('lastSection');
  if (last && document.getElementById(last)) {
    showSection(last);
  } else {
    showSection('overview');
  }
}

// Category to Department mapping
const categoryToDepartment = {
  'infrastructure': 'dept-public-works',
  'sanitation': 'dept-sanitation', 
  'utilities': 'dept-utilities',
  'traffic': 'dept-traffic',
  'safety': 'dept-administration',
  'environment': 'dept-administration'
};

// Department to Category mapping (reverse)
const departmentToCategories = {
  'dept-public-works': ['infrastructure'],
  'dept-sanitation': ['sanitation'],
  'dept-utilities': ['utilities'],
  'dept-traffic': ['traffic'],
  'dept-administration': ['safety', 'environment']
};

// Load issues for a specific department
function loadDepartmentIssues(departmentId) {
  const categories = departmentToCategories[departmentId] || [];
  
  if (categories.length === 0) {
    console.log('No categories found for department:', departmentId);
    return;
  }

  // Get the department container
  const departmentSection = document.getElementById(departmentId);
  if (!departmentSection) {
    console.log('Department section not found:', departmentId);
    return;
  }

  // Find the card body in the department section
  const cardBody = departmentSection.querySelector('.card-body');
  if (!cardBody) {
    console.log('Card body not found in department:', departmentId);
    return;
  }

  // Show loading state
  cardBody.innerHTML = '<p style="text-align: center; color: #64748b; padding: 24px;">Loading department issues...</p>';

  // Use cached issues instead of Firestore query to avoid index issues
  const allIssues = window.__allIssues || [];
  console.log('Loading department issues for:', departmentId, 'Categories:', categories);
  console.log('Total issues available:', allIssues.length);
  
  // If no issues are loaded yet, show a message
  if (allIssues.length === 0) {
    cardBody.innerHTML = '<p style="text-align: center; color: #64748b; padding: 24px;">No issues loaded yet. Please wait for data to load.</p>';
    return;
  }
  
  const deptIssues = allIssues.filter(issue => {
    const categoryMatch = categories.includes(issue.category);
    const departmentName = departmentId.replace('dept-', '').replace('-', ' ');
    const departmentMatch = issue.department === departmentName;
    
    console.log('Issue:', issue.title, 'Category:', issue.category, 'Department:', issue.department);
    console.log('Category match:', categoryMatch, 'Department match:', departmentMatch);
    
    return categoryMatch || departmentMatch;
  });
  
  console.log('Filtered issues for department:', deptIssues.length);

  // Sort by creation date (newest first)
  deptIssues.sort((a, b) => {
    const dateA = a.createdAt && a.createdAt.toDate ? a.createdAt.toDate() : new Date(0);
    const dateB = b.createdAt && b.createdAt.toDate ? b.createdAt.toDate() : new Date(0);
    return dateB - dateA;
  });
  
  if (deptIssues.length === 0) {
    cardBody.innerHTML = '<p style="text-align: center; color: #64748b; padding: 24px;">No issues for this department</p>';
    return;
  }

  // Render the issues using the same format as other sections
  cardBody.innerHTML = deptIssues.map(renderIssueItemHTML).join('');
}

// Live dashboard data + list rendering
function loadDashboardData() {
  try {
    db.collection('issues').orderBy('createdAt', 'desc').onSnapshot((snap) => {
      const all = snap.docs.map(doc => ({ id: doc.id, ...doc.data() }));

      // Persist in memory for filters
      window.__allIssues = all;

      // Dashboard cards and recent
      updateDashboardStats(all);
      updateRecentIssues(all);

      // Section lists
      renderSimpleList('issues-total', all);
      renderSimpleList('issues-pending', all.filter(i => i.status === 'pending'));
      renderSimpleList('issues-resolved', all.filter(i => i.status === 'resolved'));
      renderSimpleList('issues-in-progress', all.filter(i => i.status === 'in-progress'));

      // Recent All view (cap list)
      renderSimpleList('issues-recent-all', all.slice(0, 50));

      // All Issues grid with filters
      renderAllIssuesGrid();

      // Map markers
      updateMapMarkers(all);
    }, (err) => {
      console.error('Issues subscription error:', err);
    });
  } catch (error) {
    console.error('Error loading dashboard data:', error);
  }
}

// Update dashboard statistics
function updateDashboardStats(issues = window.__allIssues || []) {
  const totalIssues = issues.length;
  const pendingIssues = issues.filter(issue => issue.status === 'pending').length;
  const resolvedIssues = issues.filter(issue => issue.status === 'resolved').length;
  const inProgressIssues = issues.filter(issue => issue.status === 'in-progress').length;
  
  const statCards = document.querySelectorAll('.stat-card');
  if (statCards[0]) statCards[0].querySelector('h3').textContent = totalIssues;
  if (statCards[1]) statCards[1].querySelector('h3').textContent = pendingIssues;
  if (statCards[2]) statCards[2].querySelector('h3').textContent = resolvedIssues;
  if (statCards[3]) statCards[3].querySelector('h3').textContent = inProgressIssues;
}

// Update recent issues
function updateRecentIssues(issues) {
  const recentIssues = issues.slice(0, 3);
  const issueList = document.querySelector('.issue-list');
  
  if (!issueList) return;
  
  if (recentIssues.length === 0) {
    issueList.innerHTML = '<p style="text-align: center; color: #64748b; padding: 20px;">No issues found</p>';
    return;
  }
  
  issueList.innerHTML = recentIssues.map(issue => renderIssueItemHTML(issue)).join('');
}

// Update map markers
function updateMapMarkers(issues = window.__allIssues || []) {
  if (typeof map !== 'undefined') {
    map.eachLayer((layer) => {
      if (layer instanceof L.Marker) {
        map.removeLayer(layer);
      }
    });
    
    issues.forEach(issue => {
      if (issue.latitude && issue.longitude) {
        const marker = L.marker([issue.latitude, issue.longitude]).addTo(map);
        marker.bindPopup(`
          <div>
            <h4>${issue.title}</h4>
            <p>${issue.description}</p>
            <p><strong>Status:</strong> ${issue.status}</p>
            <p><strong>Priority:</strong> ${issue.priority}</p>
          </div>
        `);
      }
    });
  }
}

// -------- UI RENDERING HELPERS --------
function renderIssueItemHTML(issue) {
  const img = issue.image || issue.imageUrl || 'https://via.placeholder.com/60x60/EF4444/FFFFFF?text=I';
  const address = issue.address || issue.location || 'Unknown location';
  const status = (issue.status || 'pending');
  const statusText = String(status).replace('-', ' ');
  const time = issue.createdAt && issue.createdAt.toDate ? formatTimeAgo(issue.createdAt.toDate())
            : (issue.createdAt instanceof Date ? formatTimeAgo(issue.createdAt) : '');
  const desc = issue.description || '';
  const title = issue.title || 'Issue';
  return `
    <div class="issue-item" onclick="openIssueDetail('${issue.id}')" style="cursor:pointer;">
      <div class="issue-image">
        <img src="${img}" alt="${title}">
      </div>
      <div class="issue-details">
        <h4>${title}</h4>
        <p>${desc}</p>
        <div class="issue-meta">
          <span class="issue-location"><i class="fas fa-map-marker-alt"></i> ${address}</span>
          <span class="issue-time">${time}</span>
        </div>
      </div>
      <div class="issue-status">
        <span class="status-badge ${status}">${statusText}</span>
      </div>
    </div>`;
}

function renderSimpleList(sectionId, list) {
  const body = document.querySelector(`#${sectionId} .card .card-body`);
  if (!body) return;
  if (!list || list.length === 0) {
    body.innerHTML = '<p style="text-align: center; color: #64748b; padding: 24px;">No issues yet</p>';
    return;
  }
  body.innerHTML = list.map(renderIssueItemHTML).join('');
}

function renderAllIssuesGrid() {
  const container = document.querySelector('.issues-grid');
  if (!container) return;
  const all = Array.isArray(window.__allIssues) ? window.__allIssues : [];
  const statusSel = document.getElementById('statusFilter');
  const categorySel = document.getElementById('categoryFilter');
  const status = statusSel ? statusSel.value : '';
  const category = categorySel ? categorySel.value : '';
  let filtered = all.slice();
  if (status) filtered = filtered.filter(i => i.status === status);
  if (category) filtered = filtered.filter(i => i.category === category);
  if (filtered.length === 0) {
    container.innerHTML = '<div class="card"><div class="card-body"><p style="text-align:center;color:#64748b;padding:24px;">No issues yet</p></div></div>';
    return;
  }
  container.innerHTML = filtered.map(i => `<div class="card"><div class="card-body">${renderIssueItemHTML(i)}</div></div>`).join('');
}

// Hook up filters for All Issues
const __statusFilter = document.getElementById('statusFilter');
const __categoryFilter = document.getElementById('categoryFilter');
if (__statusFilter) __statusFilter.addEventListener('change', renderAllIssuesGrid);
if (__categoryFilter) __categoryFilter.addEventListener('change', renderAllIssuesGrid);

// -------- Issue Detail Routing & Editing --------
function openIssueDetail(issueId) {
  try { localStorage.setItem('lastSection', 'issue-detail'); } catch (_) {}
  const body = document.getElementById('issueDetailBody');
  if (body) body.innerHTML = '<p style="text-align:center;color:#64748b;padding:24px;">Loading issue details...</p>';
  showSection('issue-detail');

  db.collection('issues').doc(issueId).get().then((doc) => {
    if (!doc.exists) {
      if (body) body.innerHTML = '<p style="text-align:center;color:#ef4444;padding:24px;">Issue not found</p>';
      return;
    }
    const issue = { id: doc.id, ...doc.data() };
    renderIssueDetailForm(issue);
  }).catch((err) => {
    if (body) body.innerHTML = '<p style="text-align:center;color:#ef4444;padding:24px;">Failed to load issue</p>';
    console.error(err);
  });
}

function renderIssueDetailForm(issue) {
  const body = document.getElementById('issueDetailBody');
  if (!body) return;
  const created = issue.createdAt && issue.createdAt.toDate ? formatTimeAgo(issue.createdAt.toDate()) : '';
  const img = issue.image || issue.imageUrl || 'https://via.placeholder.com/120x120/94A3B8/FFFFFF?text=IMG';
  const afterImg = issue.afterImageUrl || 'https://via.placeholder.com/120x120/94A3B8/FFFFFF?text=No+After+Photo';
  
  body.innerHTML = `
    <div style="display:flex; gap:20px; flex-wrap:wrap;">
      <div style="flex:1 1 260px; min-width:260px;">
        <div style="display:flex; gap:12px; align-items:center; margin-bottom:12px;">
          <img src="${img}" alt="${issue.title || 'Issue'}" style="width:80px;height:80px;border-radius:10px;object-fit:cover;">
          <div>
            <div class="status-badge ${issue.status || 'pending'}">${String(issue.status || 'pending').replace('-', ' ')}</div>
            <div style="color:#64748b; font-size:12px; margin-top:6px;">${created}</div>
          </div>
        </div>
        <label class="setting-item" style="display:block; margin-bottom:10px;">
          <div style="font-size:12px;color:#64748b;margin-bottom:6px;">Title</div>
          <input id="issueTitle" class="setting-input" type="text" value="${escapeHTML(issue.title || '')}">
        </label>
        <label class="setting-item" style="display:block; margin-bottom:10px;">
          <div style="font-size:12px;color:#64748b;margin-bottom:6px;">Description</div>
          <textarea id="issueDescription" class="setting-input" rows="4">${escapeHTML(issue.description || '')}</textarea>
        </label>
      </div>
      <div style="flex:1 1 240px; min-width:240px;">
        <div class="setting-item" style="margin-bottom:10px;">
          <label style="display:block; font-size:12px;color:#64748b;margin-bottom:6px;">Status</label>
          <select id="issueStatus" class="setting-input">
            <option value="pending" ${issue.status==='pending'?'selected':''}>Pending</option>
            <option value="in-progress" ${issue.status==='in-progress'?'selected':''}>In Progress</option>
            <option value="resolved" ${issue.status==='resolved'?'selected':''}>Resolved</option>
          </select>
        </div>
        <div class="setting-item" style="margin-bottom:10px;">
          <label style="display:block; font-size:12px;color:#64748b;margin-bottom:6px;">Category</label>
          <select id="issueCategory" class="setting-input">
            <option value="">Select</option>
            <option value="infrastructure" ${issue.category==='infrastructure'?'selected':''}>Infrastructure</option>
            <option value="sanitation" ${issue.category==='sanitation'?'selected':''}>Sanitation</option>
            <option value="utilities" ${issue.category==='utilities'?'selected':''}>Utilities</option>
            <option value="traffic" ${issue.category==='traffic'?'selected':''}>Traffic</option>
          </select>
        </div>
        <div class="setting-item" style="margin-bottom:10px;">
          <label style="display:block; font-size:12px;color:#64748b;margin-bottom:6px;">Priority</label>
          <select id="issuePriority" class="setting-input">
            <option value="low" ${issue.priority==='low'?'selected':''}>Low</option>
            <option value="medium" ${issue.priority==='medium'?'selected':''}>Medium</option>
            <option value="high" ${issue.priority==='high'?'selected':''}>High</option>
          </select>
        </div>
        <div class="setting-item" style="margin-bottom:10px;">
          <label style="display:block; font-size:12px;color:#64748b;margin-bottom:6px;">Address</label>
          <input id="issueAddress" class="setting-input" type="text" value="${escapeHTML(issue.address || issue.location || '')}">
        </div>
        <div style="display:flex; gap:8px; margin-top:14px;">
          <button class="btn btn-primary" onclick="saveIssueEdits('${issue.id}')"><i class="fas fa-save"></i> Save</button>
          <button class="btn btn-danger" onclick="deleteIssue('${issue.id}')"><i class="fas fa-trash"></i> Delete</button>
        </div>
      </div>
    </div>
    
    <!-- Photo Upload Section -->
    <div style="margin-top:30px; padding:24px; background:linear-gradient(135deg, #667eea 0%, #764ba2 100%); border-radius:16px; border:1px solid #4f46e5; box-shadow:0 10px 25px rgba(102, 126, 234, 0.15);">
      <h3 style="margin:0 0 20px 0; color:#ffffff; font-size:18px; font-weight:600; text-shadow:0 1px 2px rgba(0,0,0,0.1);">
        <i class="fas fa-camera" style="margin-right:8px;"></i>Photo Management
      </h3>
      
      <!-- Before Photo -->
      <div style="margin-bottom:24px; padding:16px; background:rgba(255,255,255,0.1); border-radius:12px; backdrop-filter:blur(10px);">
        <h4 style="margin:0 0 12px 0; color:#ffffff; font-size:14px; font-weight:500;">Before Photo (Reported by Citizen)</h4>
        <img src="${img}" alt="Before photo" style="width:200px; height:150px; border-radius:12px; border:2px solid rgba(255,255,255,0.3); object-fit:cover; box-shadow:0 4px 12px rgba(0,0,0,0.2);">
      </div>
      
      <!-- After Photo Upload -->
      <div style="padding:16px; background:rgba(255,255,255,0.1); border-radius:12px; backdrop-filter:blur(10px);">
        <h4 style="margin:0 0 12px 0; color:#ffffff; font-size:14px; font-weight:500;">After Photo (Resolution Evidence)</h4>
        <div class="after-photo-container" style="margin-bottom:16px;">
          ${issue.afterImageUrl ? `
            <img src="${issue.afterImageUrl}" alt="After photo" style="width:200px; height:150px; border-radius:12px; border:2px solid rgba(255,255,255,0.3); object-fit:cover; box-shadow:0 4px 12px rgba(0,0,0,0.2);">
          ` : `
            <p style="color:rgba(255,255,255,0.8); font-size:14px; margin:0; font-style:italic;">
              <i class="fas fa-info-circle" style="margin-right:6px;"></i>No after photo uploaded yet
            </p>
          `}
        </div>
        
        <input type="file" id="afterPhotoInput_${issue.id}" accept="image/*" style="display:none;" onchange="uploadAfterPhotoSupabase('${issue.id}')">
        <button class="btn" onclick="document.getElementById('afterPhotoInput_${issue.id}').click()" id="uploadBtn_${issue.id}" style="background:linear-gradient(135deg, #10b981 0%, #059669 100%); color:#ffffff; border:none; padding:12px 20px; border-radius:8px; font-weight:500; box-shadow:0 4px 12px rgba(16, 185, 129, 0.3); transition:all 0.3s ease;">
          <i class="fas fa-upload"></i> ${issue.afterImageUrl ? 'Update After Photo' : 'Upload After Photo'}
        </button>
        
        <div id="uploadProgress_${issue.id}" style="margin-top:12px; display:none;">
          <div style="background:rgba(255,255,255,0.2); border-radius:6px; height:6px; overflow:hidden; border:1px solid rgba(255,255,255,0.3);">
            <div id="progressBar_${issue.id}" style="background:linear-gradient(90deg, #10b981 0%, #34d399 100%); height:100%; width:0%; transition:width 0.3s ease; box-shadow:0 0 8px rgba(16, 185, 129, 0.5);"></div>
          </div>
          <p style="margin:8px 0 0 0; font-size:12px; color:rgba(255,255,255,0.9); font-weight:500;">
            <i class="fas fa-spinner fa-spin" style="margin-right:6px;"></i>Uploading...
          </p>
        </div>
      </div>
    </div>`;
}

function escapeHTML(str) {
  return String(str).replace(/[&<>"']/g, (c) => ({ '&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;','\'':'&#39;' }[c] ));
}

// Simple upload function using Supabase (fallback)
async function uploadAfterPhoto(issueId) {
  // This function is replaced by uploadAfterPhotoSupabase
  console.log('Using Supabase upload function');
  await uploadAfterPhotoSupabase(issueId);
}

function saveIssueEdits(id) {
  const payload = {
    title: document.getElementById('issueTitle') ? document.getElementById('issueTitle').value.trim() : undefined,
    description: document.getElementById('issueDescription') ? document.getElementById('issueDescription').value.trim() : undefined,
    status: document.getElementById('issueStatus') ? document.getElementById('issueStatus').value : undefined,
    category: document.getElementById('issueCategory') ? document.getElementById('issueCategory').value : undefined,
    priority: document.getElementById('issuePriority') ? document.getElementById('issuePriority').value : undefined,
    address: document.getElementById('issueAddress') ? document.getElementById('issueAddress').value.trim() : undefined,
    updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
  };
  Object.keys(payload).forEach(k => payload[k] === undefined && delete payload[k]);
  const doWrite = () => db.collection('issues').doc(id).set(payload, { merge: true }).then(() => {
    try {
      applyLocalIssueUpdate(id, payload);
      const statusSel = document.getElementById('issueStatus');
      const badge = document.querySelector('#issueDetailBody .status-badge');
      if (statusSel && badge) {
        badge.className = `status-badge ${statusSel.value}`;
        badge.textContent = String(statusSel.value).replace('-', ' ');
      }
    } catch (_) {}
  }).catch((err) => {
    alert('Failed to save issue: ' + (err && (err.message || err.code) || ''));
  });
  if (auth && auth.currentUser && auth.currentUser.getIdToken) {
    auth.currentUser.getIdToken(true).then(doWrite).catch(doWrite);
  } else {
    doWrite();
  }
}

function updateIssueField(id, field, value) {
  const payload = { [field]: value, updatedAt: firebase.firestore.FieldValue.serverTimestamp() };
  const doWrite = () => db.collection('issues').doc(id).set(payload, { merge: true }).catch((err) => {
    alert('Failed to update: ' + (err && (err.message || err.code) || ''));
  });
  if (auth && auth.currentUser && auth.currentUser.getIdToken) {
    auth.currentUser.getIdToken(true).then(doWrite).catch(doWrite);
  } else {
    doWrite();
  }
}

// Delete issue with confirmation
async function deleteIssue(issueId) {
  const allIssues = window.__allIssues || [];
  const issue = allIssues.find(i => i.id === issueId);
  if (!issue) return;
  
  const confirmed = confirm(`Are you sure you want to delete this issue?\n\nTitle: ${issue.title}\n\nThis action cannot be undone.`);
  
  if (!confirmed) return;
  
  try {
    await db.collection('issues').doc(issueId).delete();
    
    // Show success notification
    showNotification('Issue deleted successfully', 'success');
    
    // Remove from local array
    window.__allIssues = allIssues.filter(i => i.id !== issueId);
    
    // Update UI
    updateDashboardStats(window.__allIssues);
    updateRecentIssues(window.__allIssues);
    updateMapMarkers(window.__allIssues);
    
    // Update all issue lists
    renderSimpleList('issues-total', window.__allIssues);
    renderSimpleList('issues-pending', window.__allIssues.filter(i => i.status === 'pending'));
    renderSimpleList('issues-resolved', window.__allIssues.filter(i => i.status === 'resolved'));
    renderSimpleList('issues-in-progress', window.__allIssues.filter(i => i.status === 'in-progress'));
    renderSimpleList('issues-recent-all', window.__allIssues.slice(0, 50));
    
    // Update department issues
    renderDepartmentIssues();
    
    // Update all issues grid
    renderAllIssuesGrid();
    
    // Go back to issues list
    showSection('issues');
    
  } catch (error) {
    console.error('Error deleting issue:', error);
    showNotification('Failed to delete issue: ' + error.message, 'error');
  }
}

// Show notification
function showNotification(message, type = 'info') {
  const notification = document.createElement('div');
  notification.className = `notification notification-${type}`;
  notification.style.cssText = `
    position: fixed;
    top: 20px;
    right: 20px;
    background: ${type === 'success' ? 'var(--success-color)' : type === 'error' ? 'var(--danger-color)' : 'var(--info-color)'};
    color: white;
    padding: 1rem 1.5rem;
    border-radius: 8px;
    box-shadow: var(--shadow-lg);
    z-index: 10000;
    animation: slideIn 0.3s ease-out;
  `;
  notification.textContent = message;
  
  document.body.appendChild(notification);
  
  // Remove after 3 seconds
  setTimeout(() => {
    notification.style.animation = 'slideOut 0.3s ease-in';
    setTimeout(() => {
      if (notification.parentNode) {
        notification.parentNode.removeChild(notification);
      }
    }, 300);
  }, 3000);
}

// Render department-specific issues
function renderDepartmentIssues() {
  const allIssues = window.__allIssues || [];
  const departments = [
    { id: 'dept-public-works', categories: ['infrastructure'], name: 'Public Works' },
    { id: 'dept-sanitation', categories: ['sanitation'], name: 'Sanitation' },
    { id: 'dept-utilities', categories: ['utilities'], name: 'Utilities' },
    { id: 'dept-traffic', categories: ['traffic'], name: 'Traffic' },
    { id: 'dept-administration', categories: ['safety', 'environment'], name: 'Administration' }
  ];
  
  departments.forEach(dept => {
    const deptIssues = allIssues.filter(issue => 
      dept.categories.includes(issue.category) || 
      issue.department === dept.name
    );
    renderSimpleList(dept.id, deptIssues);
    updateDepartmentStats(dept.id, deptIssues);
  });
}

// Update department stats on department cards
function updateDepartmentStats(deptId, issues) {
  const totalIssues = issues.length;
  const pendingIssues = issues.filter(issue => issue.status === 'pending').length;
  const inProgressIssues = issues.filter(issue => issue.status === 'in-progress').length;
  const resolvedIssues = issues.filter(issue => issue.status === 'resolved').length;
  
  // Find the department card and update stats
  const deptCard = document.querySelector(`[onclick="showSection('${deptId}')"]`);
  if (deptCard) {
    const statsDiv = deptCard.querySelector('.department-stats');
    if (statsDiv) {
      statsDiv.innerHTML = `
        <div style="display: flex; justify-content: space-between; margin-top: 12px; font-size: 12px; color: #64748b;">
          <span>Total: ${totalIssues}</span>
          <span>Pending: ${pendingIssues}</span>
          <span>In Progress: ${inProgressIssues}</span>
          <span>Resolved: ${resolvedIssues}</span>
        </div>
      `;
    }
  }
}

// Update local cache and rerender all dependent UI instantly
function applyLocalIssueUpdate(issueId, partial) {
  if (!Array.isArray(window.__allIssues)) return;
  const idx = window.__allIssues.findIndex(i => i.id === issueId);
  if (idx >= 0) {
    window.__allIssues[idx] = { ...window.__allIssues[idx], ...partial };
  }
  const all = window.__allIssues.slice();
  updateDashboardStats(all);
  renderSimpleList('issues-total', all);
  renderSimpleList('issues-pending', all.filter(i => i.status === 'pending'));
  renderSimpleList('issues-resolved', all.filter(i => i.status === 'resolved'));
  renderSimpleList('issues-in-progress', all.filter(i => i.status === 'in-progress'));
  renderSimpleList('issues-recent-all', all.slice(0, 50));
  renderAllIssuesGrid();
  renderDepartmentIssues();
  
  // Update analytics charts if they exist
  if (categoryChart || timelineChart) {
    loadAnalyticsCharts();
  }
}

// Sample data retained for local testing (not auto-loaded)
function loadSampleData() {
  const sampleIssues = [
    { id: '1', title: 'Pothole on Main Street', description: 'Large pothole causing traffic issues', status: 'pending', priority: 'high', address: 'Sector 5, Ranchi', imageUrl: 'https://via.placeholder.com/60x60/EF4444/FFFFFF?text=P', createdAt: new Date(Date.now() - 2 * 60 * 60 * 1000) },
    { id: '2', title: 'Streetlight Not Working', description: 'Streetlight near the park is not functioning', status: 'in-progress', priority: 'medium', address: 'Sector 3, Ranchi', imageUrl: 'https://via.placeholder.com/60x60/F59E0B/FFFFFF?text=S', createdAt: new Date(Date.now() - 4 * 60 * 60 * 1000) },
    { id: '3', title: 'Overflowing Trash Bin', description: 'Trash bin is full and overflowing', status: 'resolved', priority: 'low', address: 'Sector 7, Ranchi', imageUrl: 'https://via.placeholder.com/60x60/10B981/FFFFFF?text=T', createdAt: new Date(Date.now() - 6 * 60 * 60 * 1000) },
    { id: '4', title: 'Broken Traffic Signal', description: 'Traffic signal at intersection not working', status: 'pending', priority: 'high', address: 'Sector 2, Ranchi', imageUrl: 'https://via.placeholder.com/60x60/8B5CF6/FFFFFF?text=TS', createdAt: new Date(Date.now() - 1 * 60 * 60 * 1000) },
    { id: '5', title: 'Water Leakage', description: 'Water pipe leaking on the sidewalk', status: 'in-progress', priority: 'medium', address: 'Sector 4, Ranchi', imageUrl: 'https://via.placeholder.com/60x60/06B6D4/FFFFFF?text=W', createdAt: new Date(Date.now() - 3 * 60 * 60 * 1000) },
  ];
  updateDashboardStats(sampleIssues);
  updateRecentIssues(sampleIssues);
  updateMapMarkers(sampleIssues);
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

// Initialize map when page loads
let map;
let userLocationMarker = null;
let userAccuracyCircle = null;

document.addEventListener('DOMContentLoaded', function() {
  map = L.map('map').setView([23.3441, 85.3096], 12);
  
  L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
    attribution: ' OpenStreetMap contributors'
  }).addTo(map);

  // Attempt to center on user's current location initially
  locateAndShowUser();
});

// Navigation functionality
document.querySelectorAll('.nav-item').forEach(item => {
  item.addEventListener('click', (e) => {
    e.preventDefault();
    const section = item.dataset.section;
    showSection(section);
  });
});

function showSection(sectionId) {
  document.querySelectorAll('.content-section').forEach(section => {
    section.classList.remove('active');
  });
  
  const targetSection = document.getElementById(sectionId);
  if (targetSection) {
    targetSection.classList.add('active');
    try { localStorage.setItem('lastSection', sectionId); } catch (_) {}
  }
  
  document.querySelectorAll('.nav-item').forEach(item => {
    item.classList.remove('active');
  });
  
  const activeItem = document.querySelector(`[data-section="${sectionId}"]`);
  if (activeItem) {
    activeItem.classList.add('active');
  }

  // Ensure map renders fully and try to show user location when opening map
  if (sectionId === 'map' && typeof map !== 'undefined') {
    setTimeout(() => {
      map.invalidateSize();
      locateAndShowUser();
    }, 50);
  }

  // Load department issues when a department section is shown
  if (sectionId.startsWith('dept-')) {
    setTimeout(() => {
      loadDepartmentIssues(sectionId);
    }, 100);
  }

  // Load analytics charts when analytics section is shown
  if (sectionId === 'analytics') {
    setTimeout(() => {
      loadAnalyticsCharts();
    }, 100);
  }
}

// Analytics Charts
let categoryChart = null;
let timelineChart = null;

function loadAnalyticsCharts() {
  const allIssues = window.__allIssues || [];
  
  if (allIssues.length === 0) {
    console.log('No issues available for analytics');
    return;
  }

  // Create Issues by Category chart
  createCategoryChart(allIssues);
  
  // Create Resolution Timeline chart
  createTimelineChart(allIssues);
}

function createCategoryChart(issues) {
  const ctx = document.getElementById('categoryChart');
  if (!ctx) return;

  // Destroy existing chart if it exists
  if (categoryChart) {
    categoryChart.destroy();
  }

  // Count issues by category
  const categoryCounts = {};
  issues.forEach(issue => {
    const category = issue.category || 'uncategorized';
    categoryCounts[category] = (categoryCounts[category] || 0) + 1;
  });

  // Prepare data for chart
  const categories = Object.keys(categoryCounts);
  const counts = Object.values(categoryCounts);
  
  // Define colors for each category
  const colors = {
    'infrastructure': '#3B82F6',
    'sanitation': '#10B981', 
    'utilities': '#F59E0B',
    'traffic': '#EF4444',
    'safety': '#8B5CF6',
    'environment': '#06B6D4',
    'uncategorized': '#6B7280'
  };

  const backgroundColors = categories.map(cat => colors[cat] || colors['uncategorized']);

  categoryChart = new Chart(ctx, {
    type: 'doughnut',
    data: {
      labels: categories.map(cat => cat.charAt(0).toUpperCase() + cat.slice(1)),
      datasets: [{
        data: counts,
        backgroundColor: backgroundColors,
        borderColor: backgroundColors,
        borderWidth: 2,
        hoverOffset: 4
      }]
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: {
        legend: {
          position: 'bottom',
          labels: {
            padding: 20,
            usePointStyle: true,
            color: '#ffffff',
            font: {
              size: 12,
              weight: '500'
            }
          }
        },
        tooltip: {
          backgroundColor: 'rgba(0, 0, 0, 0.8)',
          titleColor: '#ffffff',
          bodyColor: '#ffffff',
          borderColor: '#4f46e5',
          borderWidth: 1,
          callbacks: {
            label: function(context) {
              const label = context.label || '';
              const value = context.parsed;
              const total = context.dataset.data.reduce((a, b) => a + b, 0);
              const percentage = ((value / total) * 100).toFixed(1);
              return `${label}: ${value} (${percentage}%)`;
            }
          }
        }
      }
    }
  });
}

function createTimelineChart(issues) {
  const ctx = document.getElementById('timelineChart');
  if (!ctx) return;

  // Destroy existing chart if it exists
  if (timelineChart) {
    timelineChart.destroy();
  }

  // Get last 30 days
  const endDate = new Date();
  const startDate = new Date();
  startDate.setDate(startDate.getDate() - 30);

  // Create date labels for last 30 days
  const dateLabels = [];
  const resolvedData = [];
  const pendingData = [];
  const inProgressData = [];

  for (let i = 29; i >= 0; i--) {
    const date = new Date();
    date.setDate(date.getDate() - i);
    dateLabels.push(date.toLocaleDateString('en-US', { month: 'short', day: 'numeric' }));
    
    // Count issues by status for this date
    const dayIssues = issues.filter(issue => {
      const issueDate = issue.createdAt && issue.createdAt.toDate ? 
        issue.createdAt.toDate() : new Date(issue.createdAt || 0);
      return issueDate.toDateString() === date.toDateString();
    });

    resolvedData.push(dayIssues.filter(issue => issue.status === 'resolved').length);
    pendingData.push(dayIssues.filter(issue => issue.status === 'pending').length);
    inProgressData.push(dayIssues.filter(issue => issue.status === 'in-progress').length);
  }

  timelineChart = new Chart(ctx, {
    type: 'line',
    data: {
      labels: dateLabels,
      datasets: [
        {
          label: 'Resolved',
          data: resolvedData,
          borderColor: '#10B981',
          backgroundColor: 'rgba(16, 185, 129, 0.2)',
          tension: 0.4,
          fill: false,
          pointBackgroundColor: '#10B981',
          pointBorderColor: '#ffffff',
          pointBorderWidth: 2,
          pointRadius: 4,
          pointHoverRadius: 6
        },
        {
          label: 'In Progress',
          data: inProgressData,
          borderColor: '#F59E0B',
          backgroundColor: 'rgba(245, 158, 11, 0.2)',
          tension: 0.4,
          fill: false,
          pointBackgroundColor: '#F59E0B',
          pointBorderColor: '#ffffff',
          pointBorderWidth: 2,
          pointRadius: 4,
          pointHoverRadius: 6
        },
        {
          label: 'Pending',
          data: pendingData,
          borderColor: '#EF4444',
          backgroundColor: 'rgba(239, 68, 68, 0.2)',
          tension: 0.4,
          fill: false,
          pointBackgroundColor: '#EF4444',
          pointBorderColor: '#ffffff',
          pointBorderWidth: 2,
          pointRadius: 4,
          pointHoverRadius: 6
        }
      ]
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: {
        legend: {
          position: 'top',
          labels: {
            usePointStyle: true,
            color: '#ffffff',
            font: {
              size: 12,
              weight: '500'
            }
          }
        },
        tooltip: {
          mode: 'index',
          intersect: false,
          backgroundColor: 'rgba(0, 0, 0, 0.8)',
          titleColor: '#ffffff',
          bodyColor: '#ffffff',
          borderColor: '#4f46e5',
          borderWidth: 1
        }
      },
      scales: {
        x: {
          display: true,
          title: {
            display: true,
            text: 'Date',
            color: '#ffffff',
            font: {
              size: 12,
              weight: '500'
            }
          },
          ticks: {
            color: '#ffffff',
            font: {
              size: 10
            }
          },
          grid: {
            color: 'rgba(255, 255, 255, 0.1)'
          }
        },
        y: {
          display: true,
          title: {
            display: true,
            text: 'Number of Issues',
            color: '#ffffff',
            font: {
              size: 12,
              weight: '500'
            }
          },
          ticks: {
            color: '#ffffff',
            font: {
              size: 10
            }
          },
          grid: {
            color: 'rgba(255, 255, 255, 0.1)'
          },
          beginAtZero: true
        }
      },
      interaction: {
        mode: 'nearest',
        axis: 'x',
        intersect: false
      }
    }
  });
}

// Sign out functionality
function signOut() {
  if (auth.currentUser) {
    auth.signOut().then(() => {
      try { localStorage.removeItem('lastSection'); } catch (_) {}
      showLoginModal();
    }).catch(error => {
      console.error('Sign out error:', error);
      showLoginModal();
    });
  } else {
    showLoginModal();
  }
}

// Geolocation: center and mark current user location
function locateAndShowUser() {
  if (!navigator.geolocation || typeof map === 'undefined') return;

  navigator.geolocation.getCurrentPosition((pos) => {
    const lat = pos.coords.latitude;
    const lng = pos.coords.longitude;
    const accuracy = pos.coords.accuracy || 50;

    // Remove previous markers if any
    if (userLocationMarker) {
      map.removeLayer(userLocationMarker);
      userLocationMarker = null;
    }
    if (userAccuracyCircle) {
      map.removeLayer(userAccuracyCircle);
      userAccuracyCircle = null;
    }

    // Add a prominent marker and accuracy circle
    userLocationMarker = L.circleMarker([lat, lng], {
      radius: 8,
      color: '#2563eb',
      weight: 2,
      fillColor: '#3b82f6',
      fillOpacity: 0.9,
    }).addTo(map).bindPopup('<strong>Your location</strong>');

    userAccuracyCircle = L.circle([lat, lng], {
      radius: accuracy,
      color: '#60a5fa',
      fillColor: '#93c5fd',
      fillOpacity: 0.2,
      weight: 1,
    }).addTo(map);

    map.setView([lat, lng], 14, { animate: true });

    // Try to set city name from reverse-geocoding via Nominatim (best-effort)
    try {
      fetch(`https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=${lat}&lon=${lng}`)
        .then(r => r.json())
        .then(data => {
          const city = (data && (data.address && (data.address.city || data.address.town || data.address.village || data.address.county))) || null;
          if (cityNameInput && city) {
            cityNameInput.value = city;
          }
        })
        .catch(() => {});
    } catch (_) {}
  }, (err) => {
    // On error, keep default center; no alerts for now
    console.warn('Geolocation failed or denied', err);
  }, { enableHighAccuracy: true, timeout: 8000, maximumAge: 30000 });
}

// Notifications handlers
if (notificationsBtn) {
  notificationsBtn.addEventListener('click', (e) => {
    e.stopPropagation();
    if (!notificationsDropdown) return;
    const isOpen = notificationsDropdown.style.display === 'block';
    notificationsDropdown.style.display = isOpen ? 'none' : 'block';
  });
}

document.addEventListener('click', (e) => {
  if (!notificationsDropdown || !notificationsBtn) return;
  if (!notificationsBtn.contains(e.target)) {
    notificationsDropdown.style.display = 'none';
  }
});

if (clearNotificationsBtn) {
  clearNotificationsBtn.addEventListener('click', (e) => {
    e.stopPropagation();
    notifications = [];
    renderNotifications();
  });
}

function renderNotifications() {
  if (!notificationsList || !notificationCount) return;
  notificationsList.innerHTML = '';
  if (notifications.length === 0) {
    const empty = document.createElement('p');
    empty.className = 'notifications-empty';
    empty.textContent = 'No notifications';
    notificationsList.appendChild(empty);
    notificationCount.style.display = 'none';
  } else {
    notifications.forEach((n) => {
      const item = document.createElement('div');
      item.className = 'notification-item';
      item.innerHTML = `
        <div class="notification-icon"><i class="fas fa-info"></i></div>
        <div class="notification-content">
          <div class="notification-title">${n.title}</div>
          <div class="notification-time">${n.time || ''}</div>
        </div>
      `;
      notificationsList.appendChild(item);
    });
    notificationCount.textContent = String(notifications.length);
    notificationCount.style.display = 'inline-block';
  }
}

// Initial render (empty)
renderNotifications();
