// Mock Supabase Configuration (Replace with your actual Supabase credentials)
const SUPABASE_URL = 'https://your-project.supabase.co';
const SUPABASE_ANON_KEY = 'your-anon-key';

// Initialize Supabase client (commented out for now)
// const { createClient } = supabase;
// const supabaseClient = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

// Mock upload function (Replace with actual Supabase upload)
async function uploadToSupabase(file, bucketName, fileName) {
  try {
    // Create a data URL from the file for immediate display
    return new Promise((resolve, reject) => {
      const reader = new FileReader();
      reader.onload = function(e) {
        resolve(e.target.result);
      };
      reader.onerror = function(error) {
        reject(error);
      };
      reader.readAsDataURL(file);
    });
  } catch (error) {
    console.error('Upload error:', error);
    throw error;
  }
}

// Upload after photo using Supabase
async function uploadAfterPhotoSupabase(issueId) {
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
    const button = document.getElementById(`uploadBtn_${issueId}`);
    const progressDiv = document.getElementById(`uploadProgress_${issueId}`);
    const progressBar = document.getElementById(`progressBar_${issueId}`);
    
    const originalText = button.innerHTML;
    button.innerHTML = '<i class="fas fa-spinner fa-spin"></i> Uploading...';
    button.disabled = true;
    progressDiv.style.display = 'block';
    
    // Simulate progress (Supabase doesn't have built-in progress tracking)
    let progress = 0;
    const progressInterval = setInterval(() => {
      progress += Math.random() * 20;
      if (progress > 90) progress = 90;
      progressBar.style.width = progress + '%';
    }, 200);
    
    // Upload to Supabase
    const fileName = `after-photos/${issueId}_${Date.now()}.jpg`;
    const downloadURL = await uploadToSupabase(file, 'after-photos', fileName);
    
    clearInterval(progressInterval);
    progressBar.style.width = '100%';
    
    // Update issue document with after photo URL
    await db.collection('issues').doc(issueId).set({
      afterImageUrl: downloadURL,
      updatedAt: firebase.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    
    // Show success message
    alert('After photo uploaded successfully!');
    
    // Immediately update the UI to show the new photo
    const photoContainer = document.querySelector(`#afterPhotoInput_${issueId}`).closest('div').querySelector('.after-photo-container');
    if (photoContainer) {
      // Update the photo immediately
      photoContainer.innerHTML = `
        <img src="${downloadURL}" alt="After photo" style="width:200px; height:150px; border-radius:12px; border:2px solid rgba(255,255,255,0.3); object-fit:cover; box-shadow:0 4px 12px rgba(0,0,0,0.2);">
      `;
      
      // Update button text
      const button = document.getElementById(`uploadBtn_${issueId}`);
      button.innerHTML = '<i class="fas fa-upload"></i> Update After Photo';
      
      console.log('Photo updated in UI:', downloadURL);
    }
    
    // Hide progress
    progressDiv.style.display = 'none';
    button.innerHTML = originalText;
    button.disabled = false;
    
  } catch (error) {
    console.error('Error uploading after photo:', error);
    alert('Failed to upload after photo: ' + error.message);
    
    // Reset button state
    const button = document.getElementById(`uploadBtn_${issueId}`);
    button.innerHTML = originalText;
    button.disabled = false;
    document.getElementById(`uploadProgress_${issueId}`).style.display = 'none';
  }
}
