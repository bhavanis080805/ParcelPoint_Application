(() => {
  async function showBuildInfo() {
    const badge = document.createElement('div');

    Object.assign(badge.style, {
      position: 'fixed',
      right: '18px',
      bottom: '18px',
      zIndex: '99999',
      background: '#111827',
      color: '#ffffff',
      padding: '12px 16px',
      borderRadius: '10px',
      border: '1px solid #34d399',
      boxShadow: '0 4px 16px rgba(0,0,0,0.2)',
      fontFamily: 'Arial, sans-serif',
      maxWidth: 'calc(100vw - 36px)'
    });

    const heading = document.createElement('div');
    heading.textContent = 'PARCELPOINT · DEPLOYED BUILD';

    Object.assign(heading.style, {
      fontSize: '10px',
      color: '#9ca3af',
      fontWeight: 'bold',
      marginBottom: '5px'
    });

    const build = document.createElement('div');
    build.textContent = 'Loading version...';

    Object.assign(build.style, {
      fontSize: '14px',
      fontWeight: 'bold',
      overflowWrap: 'anywhere'
    });

    const status = document.createElement('div');
    status.textContent = 'Deployment version information';

    Object.assign(status.style, {
      fontSize: '10px',
      color: '#86efac',
      marginTop: '5px'
    });

    badge.append(heading, build, status);
    document.body.appendChild(badge);

    try {
      const response = await fetch(
        '/version.json?time=' + Date.now(),
        { cache: 'no-store' }
      );

      if (!response.ok) {
        throw new Error('Version unavailable');
      }

      const data = await response.json();

      build.textContent = data.build || data.version || 'Unknown';
      status.textContent = 'Deployment successful';
    } catch {
      build.textContent = 'Version unavailable';
      status.textContent = 'Could not load build information';
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', showBuildInfo, {
      once: true
    });
  } else {
    showBuildInfo();
  }
})();
