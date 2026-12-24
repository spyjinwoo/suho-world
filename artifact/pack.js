// game.json의 장면과 스크립트, 그리고 그림과 글꼴 파일을 고도가 읽는 묶음(PCK)으로 만든다.
// 묶음 형식: https://github.com/godotengine/godot/blob/4.8-stable/core/io/file_access_pack.cpp
'use strict';

const utf8 = new TextEncoder();

function toBase64(bytes) {
	let text = '';
	for (let i = 0; i < bytes.length; i += 0x8000) {
		text += String.fromCharCode(...bytes.subarray(i, i + 0x8000));
	}
	return btoa(text);
}

async function load(path) {
	const response = await fetch(path);
	if (!response.ok) {
		throw new Error(path + ': ' + response.status);
	}
	return response;
}

// 그림 파일 -> 고도 ImageTexture 텍스트 리소스
async function imageResource(path) {
	const url = URL.createObjectURL(await (await load(path)).blob());
	const image = new Image();
	image.src = url;
	await image.decode();
	const canvas = document.createElement('canvas');
	canvas.width = image.naturalWidth;
	canvas.height = image.naturalHeight;
	const context = canvas.getContext('2d');
	context.drawImage(image, 0, 0);
	URL.revokeObjectURL(url);
	const pixels = new Uint8Array(context.getImageData(0, 0, canvas.width, canvas.height).data.buffer);
	return `[gd_resource type="ImageTexture" load_steps=2 format=4]

[sub_resource type="Image" id="1"]
data = {
"data": PackedByteArray("${toBase64(pixels)}"),
"format": "RGBA8",
"height": ${canvas.height},
"mipmaps": false,
"width": ${canvas.width}
}

[resource]
image = SubResource("1")
`;
}

// 글꼴 파일 -> 고도 FontFile 텍스트 리소스
async function fontResource(path) {
	const bytes = new Uint8Array(await (await load(path)).arrayBuffer());
	return `[gd_resource type="FontFile" format=4]\n\n[resource]\ndata = PackedByteArray("${toBase64(bytes)}")\n`;
}

// 고도는 원본 옆의 .import 파일을 보고 변환된 리소스를 찾는다.
function converted(path, type, text) {
	const target = 'converted/' + path.replaceAll('/', '_') + '.tres';
	return [
		{ path: target, text },
		{ path: path + '.import', text: `[remap]\n\nimporter="keep_converted"\ntype="${type}"\npath="res://${target}"\n` },
	];
}

function writePack(files) {
	const HEADER = 112;
	const align = (size) => Math.ceil(size / 16) * 16;
	const entries = files.map((file) => ({ name: utf8.encode(file.path), data: utf8.encode(file.text) }));
	const dataSize = entries.reduce((sum, entry) => sum + align(entry.data.length), 0);
	const directorySize = entries.reduce((sum, entry) => sum + 4 + align(entry.name.length) + 36, 4);
	const bytes = new Uint8Array(HEADER + dataSize + directorySize);
	const view = new DataView(bytes.buffer);
	const u32 = (at, value) => view.setUint32(at, value, true);
	const u64 = (at, value) => view.setBigUint64(at, BigInt(value), true);

	// 앞머리: "GDPC", 형식 3, 엔진 4.8.0, 상대 위치 사용, 파일 시작 위치, 목록 위치
	[0x43504447, 3, 4, 8, 0, 2].forEach((value, i) => u32(i * 4, value));
	u64(24, HEADER);
	u64(32, HEADER + dataSize);

	let at = HEADER + dataSize;
	let offset = 0;
	u32(at, entries.length);
	at += 4;
	for (const { name, data } of entries) {
		bytes.set(data, HEADER + offset);
		u32(at, align(name.length));
		bytes.set(name, at + 4);
		at += 4 + align(name.length);
		u64(at, offset);
		u64(at + 8, data.length);
		at += 36; // 위치, 크기, 확인값 16바이트(비움), 표시 4바이트(0)
		offset += align(data.length);
	}
	return bytes.buffer;
}

async function buildPack() {
	const list = await (await load('game.json')).json();
	const parts = await Promise.all(list.map(async (file) => {
		if (file.image) {
			return converted(file.path, 'ImageTexture', await imageResource(file.image));
		}
		if (file.font) {
			return converted(file.path, 'FontFile', await fontResource(file.font));
		}
		return [file];
	}));
	return writePack(parts.flat());
}
