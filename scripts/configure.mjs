#!/usr/bin/env node
/**
 * Generates every client manifest from workio.config.json.
 *
 *   node scripts/configure.mjs           write all manifests
 *   node scripts/configure.mjs --check   fail if a manifest is out of date or a skill is invalid
 *
 * One repository serves several clients, and each spells the same remote MCP
 * server differently: Claude uses "type": "http", the Agent Plugins format
 * (Codex, VS Code) "type": "streamable-http", Gemini CLI "httpUrl", Cursor a
 * plain "url". Editing them by hand is how they drift apart, so they are
 * generated and committed, and CI runs --check.
 */
import { readFileSync, writeFileSync, mkdirSync, readdirSync, existsSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const config = JSON.parse(readFileSync(join(root, 'workio.config.json'), 'utf8'));
const check = process.argv.includes('--check');

const required = ['name', 'displayName', 'description', 'version', 'serverName', 'serverUrl', 'repository'];
for (const key of required) {
    if (!config[key]) fail(`workio.config.json: "${key}" is required.`);
}
if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(config.name)) fail('workio.config.json: "name" must be lowercase kebab-case.');
if (!/^\d+\.\d+\.\d+$/.test(config.version)) fail('workio.config.json: "version" must look like 1.2.3.');
if (config.logo && !(/^\.\/assets\//.test(config.logo) && existsSync(join(root, config.logo)))) fail('workio.config.json: "logo" must be an existing file under ./assets/.');
if (!/^https:\/\/|^http:\/\/localhost/.test(config.serverUrl)) fail('workio.config.json: "serverUrl" must be https (or http://localhost for testing).');

// Sent with every MCP request, so the server's dashboard can show which
// plugin version each connected client runs. Only for clients whose MCP
// config is known to take headers.
const versionHeader = { 'X-Workio-Plugin-Version': config.version };

const common = {
    description: config.description,
    author: config.author,
    homepage: config.homepage,
    repository: `https://github.com/${config.repository}`,
    license: config.license,
    keywords: config.keywords,
};

const files = {
    // Claude Code / Claude Desktop (Code tab, Cowork). No "version": Claude
    // then tracks every commit, so auto-update delivers each change.
    '.claude-plugin/plugin.json': {
        name: config.name,
        ...common,
    },
    '.claude-plugin/marketplace.json': {
        name: config.name,
        description: config.description,
        owner: { name: config.author?.name ?? config.displayName },
        plugins: [{ name: config.name, source: './', description: config.description }],
    },
    '.mcp.json': {
        mcpServers: { [config.serverName]: { type: 'http', url: config.serverUrl, headers: versionHeader } },
    },

    // Agent Plugins 1.0: Codex (primary format), VS Code agent plugins.
    // Codex takes the listing (name, logo, colour) from its "com.openai"
    // extension; without it the plugin shows its lowercase name and a
    // placeholder icon. Asset paths are relative to the plugin root.
    'plugin.json': {
        $schema: 'https://agent-plugins.org/schemas/1.0.0/plugin.schema.json',
        name: config.name,
        version: config.version,
        ...common,
        extensions: {
            'com.openai': {
                interface: {
                    displayName: config.displayName,
                    shortDescription: config.shortDescription,
                    longDescription: config.description,
                    developerName: config.author?.name ?? config.displayName,
                    category: 'Productivity',
                    websiteURL: config.homepage,
                    brandColor: config.brandColor,
                    composerIcon: config.logo,
                    logo: config.logo,
                },
            },
        },
    },
    // Codex parses this file strictly: without "$schema", or with any field
    // beyond type, url and headers, it drops the whole file and the plugin
    // loads with skills but no server. OAuth needs no entry: the server
    // advertises it, and "codex mcp login" or the app's sign-in uses it.
    'mcp.json': {
        $schema: 'https://agent-plugins.org/schemas/1.0.0/mcp.schema.json',
        mcpServers: {
            [config.serverName]: { type: 'streamable-http', url: config.serverUrl, headers: versionHeader },
        },
    },
    '.agents/plugins/marketplace.json': {
        name: config.name,
        interface: { displayName: config.displayName },
        plugins: [{
            name: config.name,
            source: { source: 'local', path: './' },
            policy: { installation: 'AVAILABLE' },
            category: 'Productivity',
        }],
    },

    // Cursor. Its own manifest takes precedence over the root plugin.json and
    // points at a Cursor-shaped MCP file.
    '.cursor-plugin/plugin.json': {
        name: config.name,
        version: config.version,
        ...common,
        skills: './skills/',
        mcpServers: './.cursor-plugin/mcp.json',
    },
    '.cursor-plugin/mcp.json': {
        mcpServers: { [config.serverName]: { url: config.serverUrl, headers: versionHeader } },
    },
    '.cursor-plugin/marketplace.json': {
        name: config.name,
        owner: { name: config.author?.name ?? config.displayName },
        metadata: { description: config.description },
        plugins: [{ name: config.name, source: './', description: config.description }],
    },

    // Gemini CLI. Skills in skills/ are discovered automatically.
    'gemini-extension.json': {
        name: config.name,
        version: config.version,
        description: config.description,
        contextFileName: 'GEMINI.md',
        mcpServers: { [config.serverName]: { httpUrl: config.serverUrl, headers: versionHeader, oauth: { enabled: true } } },
    },

    // Antigravity 2. Its own manifest takes precedence over the root
    // plugin.json; only this format shows the display name, logo and starter
    // prompts. Servers then come from mcp_config.json, not mcp.json. OAuth
    // needs no entry: the server advertises it and Antigravity registers.
    '.antigravity-plugin/plugin.json': {
        $schema: 'https://antigravity.google/schemas/v1/plugin.json',
        name: config.name,
        displayName: config.displayName,
        version: config.version,
        ...common,
        logo: config.logo?.replace(/^\.\//, ''),
        suggestedPrompts: config.suggestedPrompts,
    },
    'mcp_config.json': {
        mcpServers: { [config.serverName]: { serverUrl: config.serverUrl, headers: versionHeader } },
    },
};

const text = {
    // Read by the workio-update skill on every client.
    VERSION: `${config.version}\n`,
};

// Installers are downloaded on their own (irm | iex, curl | bash), so the
// repository and plugin name are stamped into them instead of being read.
const stamps = {
    'install/install.ps1': [
        [/^\$Repository = '.*'$/m, `$Repository = '${config.repository}'`],
        [/^\$PluginName = '.*'$/m, `$PluginName = '${config.name}'`],
        [/^\$ServerName = '.*'$/m, `$ServerName = '${config.serverName}'`],
        [/^\$ServerUrl = '.*'$/m, `$ServerUrl = '${config.serverUrl}'`],
    ],
    'install/install.sh': [
        [/^REPOSITORY=".*"$/m, `REPOSITORY="${config.repository}"`],
        [/^PLUGIN_NAME=".*"$/m, `PLUGIN_NAME="${config.name}"`],
        [/^SERVER_NAME=".*"$/m, `SERVER_NAME="${config.serverName}"`],
        [/^SERVER_URL=".*"$/m, `SERVER_URL="${config.serverUrl}"`],
    ],
    'install/bootstrap.ps1': [
        [/^\$Repository = '.*'$/m, `$Repository = '${config.repository}'`],
    ],
    'install/bootstrap.sh': [
        [/^REPOSITORY=".*"$/m, `REPOSITORY="${config.repository}"`],
    ],
};

let stale = [];

for (const [path, content] of Object.entries(files)) {
    write(path, `${JSON.stringify(stripUndefined(content), null, 2)}\n`);
}
for (const [path, content] of Object.entries(text)) {
    write(path, content);
}
for (const [path, replacements] of Object.entries(stamps)) {
    const original = readFileSync(join(root, path), 'utf8').replace(/\r\n/g, '\n');
    write(path, replacements.reduce((source, [pattern, value]) => source.replace(pattern, () => value), original));
}

validateSkills();

if (check && stale.length > 0) {
    fail(`Out of date (run node scripts/configure.mjs): ${stale.join(', ')}`);
}

console.log(check ? 'All manifests are up to date and all skills are valid.' : `Wrote ${Object.keys(files).length + Object.keys(text).length} files for ${config.serverUrl}.`);

function write(path, content) {
    const target = join(root, path);
    const current = existsSync(target) ? readFileSync(target, 'utf8').replace(/\r\n/g, '\n') : null;

    if (current === content) return;
    if (check) { stale.push(path); return; }

    mkdirSync(dirname(target), { recursive: true });
    writeFileSync(target, content);
}

/**
 * The checks that would otherwise only surface inside a client: every skill
 * folder has a SKILL.md whose frontmatter name matches the folder.
 */
function validateSkills() {
    const dir = join(root, 'skills');
    const names = readdirSync(dir, { withFileTypes: true }).filter((e) => e.isDirectory()).map((e) => e.name);

    for (const name of names) {
        const file = join(dir, name, 'SKILL.md');
        if (!existsSync(file)) fail(`skills/${name}: SKILL.md is missing.`);

        const match = readFileSync(file, 'utf8').match(/^(?:﻿)?---\r?\n([\s\S]*?)\r?\n---/);
        if (!match) fail(`skills/${name}/SKILL.md: frontmatter is missing.`);

        const frontmatterName = match[1].match(/^name:\s*["']?([^"'\r\n]+)["']?\s*$/m)?.[1]?.trim();
        const description = match[1].match(/^description:\s*(.+)$/m)?.[1]?.trim();

        if (frontmatterName !== name) fail(`skills/${name}/SKILL.md: name "${frontmatterName}" must equal the folder name.`);
        if (!description) fail(`skills/${name}/SKILL.md: description is missing.`);
        if (description.length > 1024) fail(`skills/${name}/SKILL.md: description is longer than 1024 characters.`);
    }
}

function stripUndefined(value) {
    return JSON.parse(JSON.stringify(value));
}

function fail(message) {
    console.error(message);
    process.exit(1);
}
