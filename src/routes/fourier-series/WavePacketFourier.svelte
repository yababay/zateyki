<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 286;

	// Левая панель: пространство x (волновой пакет)
	const WAVE_X = 36;
	const WAVE_Y = 36;
	const WAVE_W = 346;
	const WAVE_H = 184;
	const MID_Y = WAVE_Y + WAVE_H * 0.5;
	const AMP_PX = 68;

	// Правая панель: спектр импульсов p (гармоники Фурье в связке)
	const SPEC_X = 412;
	const SPEC_Y = 36;
	const SPEC_W = 152;
	const SPEC_H = 184;
	const SPEC_BASE_Y = SPEC_Y + SPEC_H;

	const OBJECT_MODES = Array(
		{ id: 'electron', label: 'Электрон', k0: 14, envScale: 1.0, waveDesc: '~0,1 нм (размер атома)' },
		{ id: 'proton', label: 'Протон', k0: 28, envScale: 0.52, waveDesc: 'в 1836 раз короче' },
		{ id: 'c60', label: 'Молекула C60', k0: 54, envScale: 0.24, waveDesc: 'в 1,3 млн раз короче' }
	);

	const COMP_COLORS = Array('#38bdf8', '#22c55e', '#a855f7', '#ec4899', '#eab308');

	let spreadCount = $state(9); // число гармоник Фурье в пакете (от 1 до 25)
	let objIndex = $state(0); // 0 = электрон, 1 = протон, 2 = молекула C60
	let showComponents = $state(false);

	const packetData = $derived.by(() => {
		const mode = OBJECT_MODES[objIndex];
		const steps = 320;

		// Число нечётных/симметричных гармоник в связке
		const nWaves = spreadCount;
		// Шаг по волновому числу dk
		const dk = 0.42 / mode.envScale;
		const halfSpan = (nWaves - 1) * 0.5;

		// Веса гармоник (гауссова огибающая в импульсном пространстве)
		const weights = Array();
		const kOffsets = Array();
		let weightSum = 0;

		const sigmaK = Math.max(0.35, halfSpan * 0.52);

		for (let i = 0; i < nWaves; i += 1) {
			const idxOffset = i - halfSpan;
			const dK = idxOffset * dk;
			const w = nWaves === 1 ? 1 : Math.exp(-(idxOffset * idxOffset) / (2 * sigmaK * sigmaK));
			weights.push(w);
			kOffsets.push(dK);
			weightSum += w;
		}

		// Нормируем веса, чтобы в центре (x = 0) пик всегда был равен 1
		for (let i = 0; i < nWaves; i += 1) {
			weights[i] = weights[i] / weightSum;
		}

		// Выбираем до 5 показательных гармоник для отрисовки по отдельности
		const visibleCompIndices = Array();
		if (nWaves === 1) {
			visibleCompIndices.push(0);
		} else {
			const pickCount = Math.min(nWaves, 5);
			for (let p = 0; p < pickCount; p += 1) {
				const mappedIdx = Math.round((p / (pickCount - 1)) * (nWaves - 1));
				visibleCompIndices.push(mappedIdx);
			}
		}

		const compStrings = Array();
		for (let c = 0; c < visibleCompIndices.length; c += 1) {
			compStrings.push('');
		}

		let packetPts = '';
		let envTopPts = '';
		let envBotPts = '';

		// Координата x пробегает от -PI до +PI
		for (let s = 0; s <= steps; s += 1) {
			const u = s / steps;
			const xCoord = (u - 0.5) * 2 * Math.PI;
			const px = WAVE_X + u * WAVE_W;

			let psi = 0;
			let env = 0;

			for (let i = 0; i < nWaves; i += 1) {
				const kTotal = mode.k0 + kOffsets[i];
				const val = weights[i] * Math.cos(kTotal * xCoord);
				psi += val;
				env += weights[i] * Math.cos(kOffsets[i] * xCoord);
			}

			// Огибающая пакета (модуль суммы низкочастотных биений)
			const envAbs = Math.abs(env);
			const py = MID_Y - psi * AMP_PX;
			const eyTop = MID_Y - envAbs * AMP_PX;
			const eyBot = MID_Y + envAbs * AMP_PX;

			packetPts += `${px.toFixed(1)},${py.toFixed(1)} `;
			envTopPts += `${px.toFixed(1)},${eyTop.toFixed(1)} `;
			envBotPts += `${px.toFixed(1)},${eyBot.toFixed(1)} `;

			for (let c = 0; c < visibleCompIndices.length; c += 1) {
				const wIdx = visibleCompIndices[c];
				const kTotal = mode.k0 + kOffsets[wIdx];
				const singleVal = Math.cos(kTotal * xCoord) * 0.55;
				const cy = MID_Y - singleVal * AMP_PX;
				compStrings[c] += `${px.toFixed(1)},${cy.toFixed(1)} `;
			}
		}

		const components = Array();
		for (let c = 0; c < visibleCompIndices.length; c += 1) {
			components.push({
				color: COMP_COLORS[c % COMP_COLORS.length],
				pts: compStrings[c].trim()
			});
		}

		// Правый график: спектр гармоник Фурье (разброс импульсов dp)
		const specBars = Array();
		const maxSlots = 25;
		const slotW = SPEC_W / maxSlots;
		const barW = Math.max(2.2, slotW - 1.8);
		const maxWeight = Math.max(...weights);

		for (let slot = 0; slot < maxSlots; slot += 1) {
			const centerSlot = (maxSlots - 1) * 0.5;
			const relPos = slot - centerSlot;
			const activeIdx = Math.round(relPos + halfSpan);

			let barNorm = 0;
			if (activeIdx >= 0 && activeIdx < nWaves) {
				barNorm = weights[activeIdx] / maxWeight;
			}

			const bh = barNorm * (SPEC_H - 28);
			const bx = SPEC_X + slot * slotW + 0.9;
			const by = SPEC_BASE_Y - bh;

			specBars.push({
				bx,
				by,
				bw: barW,
				bh,
				active: barNorm > 0.01
			});
		}

		// Оценка неопределённости dx и dp для наглядных индикаторов
		const dxNorm = nWaves === 1 ? 1.0 : Math.max(0.08, (1 / Math.sqrt(nWaves)) * mode.envScale);
		const dpNorm = nWaves === 1 ? 0.04 : Math.min(1.0, (nWaves / 25) / mode.envScale);

		return {
			mode,
			packetPts: packetPts.trim(),
			envTopPts: envTopPts.trim(),
			envBotPts: envBotPts.trim(),
			components,
			specBars,
			dxPct: Math.round(dxNorm * 100),
			dpPct: Math.round(dpNorm * 100)
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Волн в связке (Фурье): <b>{spreadCount}</b></span>
			<input type="range" min="1" max="25" step="2" bind:value={spreadCount} />
		</div>

		<div class="z-widget-group">
			{#each OBJECT_MODES as om, idx}
				<button
					type="button"
					class="z-widget-btn"
					class:active={objIndex === idx}
					onclick={() => (objIndex = idx)}
				>
					{om.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check cold">
				<input type="checkbox" bind:checked={showComponents} />
				Отдельные синусоиды
			</label>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сборка волнового пакета частицы из гармоник Фурье и принцип неопределённости Гейзенберга"
		>
			<!-- ЛЕВАЯ ПАНЕЛЬ: ПРОСТРАНСТВО X (ВОЛНОВОЙ ПАКЕТ) -->
			<text
				x={WAVE_X + WAVE_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Волновой пакет в пространстве ({packetData.mode.label})
			</text>

			<rect
				x={WAVE_X}
				y={WAVE_Y}
				width={WAVE_W}
				height={WAVE_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Ось нуля -->
			<line
				x1={WAVE_X}
				y1={MID_Y}
				x2={WAVE_X + WAVE_W}
				y2={MID_Y}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<!-- Центральная метка координаты частицы -->
			<line
				x1={WAVE_X + WAVE_W * 0.5}
				y1={WAVE_Y}
				x2={WAVE_X + WAVE_W * 0.5}
				y2={WAVE_Y + WAVE_H}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="2,3"
			/>

			<!-- Отдельные гармоники связки -->
			{#if showComponents}
				{#each packetData.components as comp}
					<polyline
						points={comp.pts}
						fill="none"
						stroke={comp.color}
						stroke-width="1.1"
						stroke-opacity="0.65"
					/>
				{/each}
			{/if}

			<!-- Огибающая волнового пакета (границы частицы) -->
			{#if spreadCount > 1}
				<polyline
					points={packetData.envTopPts}
					fill="none"
					stroke="#38bdf8"
					stroke-width="1.2"
					stroke-dasharray="3,2"
				/>
				<polyline
					points={packetData.envBotPts}
					fill="none"
					stroke="#38bdf8"
					stroke-width="1.2"
					stroke-dasharray="3,2"
				/>
			{/if}

			<!-- Итоговая волна-частица (сумма гармоник Фурье) -->
			<polyline
				points={packetData.packetPts}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.1"
				stroke-linejoin="round"
			/>

			<!-- Подпись длины волны де Бройля -->
			<text
				x={WAVE_X + 8}
				y={WAVE_Y + 14}
				fill="var(--w-text-muted)"
				font-size="7.8"
			>
				Длина волны λ = h / (mv): {packetData.mode.waveDesc}
			</text>

			<text
				x={WAVE_X + WAVE_W / 2}
				y={WAVE_Y + WAVE_H + 14}
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="8"
			>
				Разброс координаты Δx: <b>{spreadCount === 1 ? '∞ (размазан везде)' : `${packetData.dxPct}%`}</b>
			</text>

			<!-- ПРАВАЯ ПАНЕЛЬ: СПЕКТР ИМПУЛЬСОВ (РАЗБРОС Δp) -->
			<text
				x={SPEC_X + SPEC_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Набор импульсов (Δp)
			</text>

			<rect
				x={SPEC_X}
				y={SPEC_Y}
				width={SPEC_W}
				height={SPEC_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			{#each packetData.specBars as bar}
				<rect
					x={bar.bx}
					y={bar.by}
					width={bar.bw}
					height={bar.bh}
					fill={bar.active ? '#38bdf8' : 'var(--w-text-dim)'}
					fill-opacity={bar.active ? '0.8' : '0.15'}
				/>
			{/each}

			<text
				x={SPEC_X + SPEC_W / 2}
				y={SPEC_Y + 14}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="7.6"
			>
				Гармоники Фурье в связке
			</text>

			<text
				x={SPEC_X + SPEC_W / 2}
				y={SPEC_Y + SPEC_H + 14}
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="8"
			>
				Разброс импульса Δp: <b>{spreadCount === 1 ? '≈ 0 (точный)' : `${packetData.dpPct}%`}</b>
			</text>

			<text
				x={W / 2}
				y="264"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8"
			>
				Принцип Гейзенберга: чем уже горб частицы (Δx) слева, тем шире веер гармоник (Δp) справа
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if spreadCount === 1}
				<b>Одиночная чистая синусоида:</b> длина волны (и импульс <b>p = h / λ</b>) заданы абсолютно точно, но волна тянется бесконечно — у частицы вообще нет определённого места в пространстве.
			{:else if objIndex === 2}
				<b>Молекула фуллерена C60 (60 атомов углерода):</b> из-за большой массы длина волны сжимается в миллион раз, а пакет превращается в узкий классический «снаряд», который легко сбивается тепловой толкотнёй.
			{:else}
				<b>Сборка волнового пакета:</b> <b>{spreadCount}</b> близких гармоник Фурье усиливают друг друга в центре и взаимно гасятся по краям. Получается компактный горб-частица, но платой за локализацию (малый <b>Δx</b>) становится разброс скоростей и импульсов (широкий веер <b>Δp</b> справа).
			{/if}
		</div>
	</div>
</div>
