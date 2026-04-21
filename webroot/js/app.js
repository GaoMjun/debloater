import { exec } from './kernelsu.js';
import { saveDisabledList } from './persistence.js';

const state = {
    apps: [],
    filteredApps: [],
    isLoading: false,
    disabledList: []
};

const elements = {
    appListContainer: document.getElementById('app-list-container'),
    loadingState: document.getElementById('loading'),
    searchInput: document.getElementById('search-input')
};

async function execKernelSU(command) {
    const result = await exec(command);
    if (result.errno !== 0) {
        throw new Error(`Command failed: ${result.stderr}`);
    }
    return result.stdout;
}

async function fetchAppList() {
    if (state.isLoading) return;
    state.isLoading = true;

    try {
        elements.loadingState.style.display = 'flex';
        elements.appListContainer.innerHTML = '';
        elements.appListContainer.appendChild(elements.loadingState);

        const output = await execKernelSU('pm list packages -f -s |grep -E "/product/app/|/product/priv-app/|/system/app/|/system/priv-app/|/system_ext/app/|/system_ext/priv-app/" |sort');
        const apps = await parseAppListFromPM(output);
        state.apps = apps;
        renderAppList();
    } catch (error) {
        renderEmptyState('无法加载应用列表');
    } finally {
        state.isLoading = false;
        elements.loadingState.style.display = 'none';
    }
}

async function parseAppListFromPM(output) {
    const apps = [];
    const lines = output.trim().split('\n');
    const seenPackages = new Set();

    for (const line of lines) {
        const trimmedLine = line.trim();
        if (!trimmedLine || !trimmedLine.startsWith('package:')) continue;

        const lastEqIndex = trimmedLine.lastIndexOf('=');
        if (lastEqIndex === -1 || lastEqIndex <= 8) continue;

        const apkPath = trimmedLine.substring(8, lastEqIndex);
        const packageName = trimmedLine.substring(lastEqIndex + 1);
        
        if (!apkPath || !packageName || !apkPath.endsWith('.apk')) continue;
        
        if (seenPackages.has(packageName)) continue;
        seenPackages.add(packageName);

        const lastSlashIndex = apkPath.lastIndexOf('/');
        const apkDir = apkPath.substring(0, lastSlashIndex);
        const appName = apkDir.split('/').pop() || packageName;

        let mounted = false;
        try {
            const result = await execKernelSU(`mountpoint -q "${apkDir}" && echo "mounted" || echo "not_mounted"`);
            mounted = result.trim() === 'mounted';
        } catch (e) {
            mounted = false;
        }

        apps.push({
            name: appName,
            package: packageName,
            apkDir: apkDir,
            icon: `ksu://icon/${packageName}`,
            mounted: mounted
        });
    }

    apps.sort((a, b) => {
        if (a.mounted !== b.mounted) {
            return b.mounted ? 1 : -1;
        }
        return (a.name || '').localeCompare(b.name || '');
    });
    return apps;
}

function getInitial(name) {
    return name.charAt(0).toUpperCase();
}

async function toggleApp(app) {
    try {
        const mountPath = app.apkDir;

        if (app.mounted) {
            await execKernelSU(`umount "${mountPath}"`);
            app.mounted = false;
            state.disabledList = state.disabledList.filter(p => p !== mountPath);
        } else {
            await execKernelSU(`mount -t tmpfs tmpfs "${mountPath}"`);
            app.mounted = true;
            state.disabledList.push(mountPath);
        }

        await saveDisabledList(state.disabledList);
        
        updateAppCardStatus(app);
    } catch (error) {
        console.error('Toggle failed:', error);
    }
}

function updateAppCardStatus(app) {
    const card = document.querySelector(`.app-card[data-package="${app.package}"]`);
    if (!card) return;

    const toggle = card.querySelector('input[data-package]');

    if (toggle) {
        toggle.checked = app.mounted;
    }
}

function createAppCard(app) {
    const isDisabled = app.mounted;
    const initial = getInitial(app.name);

    const card = document.createElement('div');
    card.className = 'app-card';
    card.setAttribute('data-package', app.package);

    card.innerHTML = `
        <div class="app-info">
            <img class="app-icon" src="${escapeHtml(app.icon)}" alt="" onerror="this.style.display='none'; this.nextElementSibling.style.display='flex';">
            <div class="app-icon-fallback" style="display: none;">${initial}</div>
            <div class="app-details">
                <div class="app-name">${escapeHtml(app.name)}</div>
                <div class="app-package">${escapeHtml(app.package)}</div>
                <div class="app-path">${escapeHtml(app.apkDir || '')}</div>
            </div>
        </div>
        <div class="app-actions">
            <label class="toggle-switch">
                <input type="checkbox"
                       data-package="${escapeHtml(app.package)}"
                       ${isDisabled ? 'checked' : ''}>
                <span class="toggle-slider"></span>
            </label>
        </div>
    `;

    const toggle = card.querySelector('input[data-package]');
    if (toggle) {
        toggle.addEventListener('change', () => {
            toggleApp(app);
        });
    }

    return card;
}

function renderAppList() {
    const searchTerm = elements.searchInput.value.toLowerCase().trim();

    state.filteredApps = state.apps.filter(app =>
        app.name.toLowerCase().includes(searchTerm) ||
        app.package.toLowerCase().includes(searchTerm)
    );

    elements.appListContainer.innerHTML = '';

    if (state.filteredApps.length === 0) {
        renderEmptyState(state.apps.length === 0 ? '暂无可用应用' : '未找到匹配的应用');
        return;
    }

    state.filteredApps.forEach(app => {
        elements.appListContainer.appendChild(createAppCard(app));
    });
}

function renderEmptyState(message) {
    elements.appListContainer.innerHTML = `
        <div class="empty-state">
            <p>${message}</p>
        </div>
    `;
}

function escapeHtml(text) {
    const div = document.createElement('div');
    div.textContent = text;
    return div.innerHTML;
}

async function init() {
    elements.searchInput.addEventListener('input', renderAppList);
    
    await fetchAppList();
}



if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
} else {
    init();
}
