import { exec } from './kernelsu.js';

const DISABLED_LIST = '/data/adb/modules/debloater/disabled.list';

export async function saveDisabledList(paths) {
    try {
        if (paths.length === 0) {
            await exec(`> ${DISABLED_LIST}`);
            return;
        }
        let cmd = '';
        for (const path of paths) {
            cmd += `echo "${path}" >> ${DISABLED_LIST} && `;
        }
        cmd = cmd.slice(0, -4);
        await exec(cmd);
    } catch (error) {
        throw error;
    }
}
