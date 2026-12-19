<script>
	import '#lib/styles/widget.scss';

	// 5 уникальных нот мелодии «В траве сидел кузнечик» (тональность ре минор)
	// От низких частот (красный) к высоким (фиолетовый)
	const PITCHES = Array(
		{ id: 'A3', label: 'Ля', sub: 'малой', freq: '220 Гц', color: '#ef4444', y: 54, ledger: true },
		{ id: 'Cs4', label: 'До♯', sub: '1-й', freq: '277 Гц', color: '#f97316', y: 46, sharp: true },
		{ id: 'D4', label: 'Ре', sub: '1-й', freq: '294 Гц', color: '#f59e0b', y: 42 },
		{ id: 'E4', label: 'Ми', sub: '1-й', freq: '330 Гц', color: '#38bdf8', y: 38 },
		{ id: 'F4', label: 'Фа', sub: '1-й', freq: '349 Гц', color: '#a855f7', y: 34 }
	);

	// 57 нот песни: 27 в куплете + 30 в припеве
	const MELODY = Array(
		'D4', 'A3', 'D4', 'A3', 'D4', 'Cs4', 'Cs4',
		'Cs4', 'A3', 'Cs4', 'A3', 'Cs4', 'D4', 'D4',
		'D4', 'A3', 'D4', 'A3', 'D4', 'Cs4', 'Cs4',
		'Cs4', 'A3', 'Cs4', 'A3', 'Cs4', 'D4',
		'D4', 'E4', 'E4', 'E4', 'E4', 'E4',
		'E4', 'F4', 'F4', 'F4', 'F4', 'F4',
		'F4', 'E4', 'D4', 'Cs4', 'D4', 'E4', 'E4',
		'D4', 'E4', 'F4', 'F4', 'F4', 'F4',
		'F4', 'E4', 'D4', 'Cs4', 'D4'
	);

	// Координаты 5 линеек первой и второй строк нотного стана
	const STAFF_LINES = Array(10, 18, 26, 34, 42, 86, 94, 102, 110, 118);

	// Горизонтальные линии сетки гистограммы (отметки 5, 10, 15)
	const HIST_GRID = Array(
		{ val: 15, y: 170 },
		{ val: 10, y: 200 },
		{ val: 5, y: 230 }
	);

	const SPEED_MODES = Array(
		{ label: 'Медленно', ms: 440 },
		{ label: 'Средне', ms: 240 },
		{ label: 'Быстро', ms: 85 }
	);

	const TOTAL_NOTES = MELODY.length;
	const MAX_COUNT = 15;

	let step = $state(0);
	let playing = $state(false);
	let speedMs = $state(240);

	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			if (step < TOTAL_NOTES) {
				step += 1;
			} else {
				playing = false;
			}
		}, speedMs);
		return () => clearInterval(timer);
	});

	function getPitch(id) {
		for (let i = 0; i < PITCHES.length; i += 1) {
			if (PITCHES[i].id === id) return PITCHES[i];
		}
		return PITCHES[0];
	}

	// Координаты всех 57 нот на двух строках стана
	const renderedNotes = $derived.by(() => {
		const list = Array();
		for (let i = 0; i < TOTAL_NOTES; i += 1) {
			const isSecondRow = i >= 27;
			const indexInRow = isSecondRow ? i - 27 : i;
			const colsInRow = isSecondRow ? 30 : 27;
			const pitch = getPitch(MELODY[i]);
			const x = 48 + (indexInRow * 512) / colsInRow;
			const yOffset = isSecondRow ? 76 : 0;
			const isPassed = i < step;

			list.push({
				index: i,
				id: pitch.id,
				color: pitch.color,
				x,
				y: pitch.y + yOffset,
				ledgerY: 50 + yOffset,
				hasLedger: Boolean(pitch.ledger),
				hasSharp: Boolean(pitch.sharp),
				isPassed,
				stemColor: isPassed ? pitch.color : 'var(--w-border-control)',
				headFill: isPassed ? pitch.color : 'var(--w-bg-stage)',
				headStroke: isPassed ? pitch.color : 'var(--w-text-dim)',
				sharpColor: isPassed ? pitch.color : 'var(--w-text-dim)'
			});
		}
		return list;
	});

	// Столбики гистограммы в нижней части сцены (y от 170 до 260)
	const histogram = $derived.by(() => {
		const counts = { A3: 0, Cs4: 0, D4: 0, E4: 0, F4: 0 };
		for (let i = 0; i < step; i += 1) {
			counts[MELODY[i]] += 1;
		}

		let currentMax = 0;
		for (let i = 0; i < PITCHES.length; i += 1) {
			const val = counts[PITCHES[i].id];
			if (val > currentMax) currentMax = val;
		}

		const bars = Array();
		for (let i = 0; i < PITCHES.length; i += 1) {
			const p = PITCHES[i];
			const count = counts[p.id];
			const barHeight = (count / MAX_COUNT) * 90;
			const x = 86 + i * 94;
			bars.push({
				id: p.id,
				label: p.label,
				sub: p.sub,
				freq: p.freq,
				color: p.color,
				count,
				x,
				cx: x + 28,
				barHeight,
				barY: 260 - barHeight,
				valFill: count > 0 ? p.color : 'var(--w-text-dim)',
				isPeak: step === TOTAL_NOTES && currentMax > 0 && count === currentMax
			});
		}
		return bars;
	});

	const activeNote = $derived(step > 0 ? renderedNotes[step - 1] : null);
	const activePitch = $derived(activeNote ? getPitch(activeNote.id) : null);

	const playBtnLabel = $derived(
		playing ? '⏸ Пауза' : step >= TOTAL_NOTES ? '↻ Сначала' : '▶ Пуск'
	);

	const footerSummary = $derived.by(() => {
		if (step === 0) {
			return {
				title: 'Партитура готова (0 из 57 нот)',
				text: 'Нажмите «▶ Пуск» или «+1 нота», чтобы прогнать курсор по мелодии и собрать частотный спектр песни.'
			};
		}
		if (step < TOTAL_NOTES && activePitch) {
			return {
				title: `Нота ${step} из ${TOTAL_NOTES}: ${activePitch.label} (${activePitch.freq})`,
				text: 'Курсор фиксирует очередную ноту и добавляет единицу в соответствующий частотный столбик внизу.'
			};
		}
		return {
			title: 'Спектр собран (57 из 57 нот)',
			text: 'Чаще всего в песне звучит нота Ре 1-й октавы (15 раз) — она образует центральный «горб», напоминающий пик излучения в таблицах Планка.'
		};
	});

	function togglePlay() {
		if (playing) {
			playing = false;
			return;
		}
		if (step >= TOTAL_NOTES) {
			step = 0;
		}
		playing = true;
	}

	function stepForward() {
		playing = false;
		if (step < TOTAL_NOTES) {
			step += 1;
		}
	}

	function jumpToEnd() {
		playing = false;
		step = TOTAL_NOTES;
	}

	function resetAll() {
		playing = false;
		step = 0;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button type="button" class="z-widget-btn play-btn" onclick={togglePlay}>
				{playBtnLabel}
			</button>
			<button
				type="button"
				class="z-widget-btn"
				disabled={step >= TOTAL_NOTES}
				onclick={stepForward}
			>
				+1 нота
			</button>
			<button
				type="button"
				class="z-widget-btn"
				disabled={step >= TOTAL_NOTES}
				onclick={jumpToEnd}
			>
				Весь спектр сразу
			</button>
			<button
				type="button"
				class="z-widget-btn"
				disabled={step === 0}
				onclick={resetAll}
			>
				Сброс
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Темп:</span>
			{#each SPEED_MODES as mode}
				<button
					type="button"
					class="z-widget-btn"
					class:active={speedMs === mode.ms}
					onclick={() => (speedMs = mode.ms)}
				>
					{mode.label}
				</button>
			{/each}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 296"
			aria-label="Разбор мелодии В траве сидел кузнечик на ноты и построение частотной гистограммы"
		>
			<!-- Подписи строк нотного стана -->
			<text x="48" y="6" fill="var(--w-text-dim)" font-size="7.5">
				Куплет: «В траве сидел кузнечик...»
			</text>
			<text x="48" y="82" fill="var(--w-text-dim)" font-size="7.5">
				Припев: «Представьте себе, представьте себе...»
			</text>

			<!-- Скрипичные ключи -->
			<text x="16" y="38" fill="var(--w-text-muted)" font-size="30">𝄞</text>
			<text x="16" y="114" fill="var(--w-text-muted)" font-size="30">𝄞</text>

			<!-- Линии обоих нотных станов -->
			{#each STAFF_LINES as lineY}
				<line
					x1="14"
					y1={lineY}
					x2="564"
					y2={lineY}
					stroke="var(--w-border-control)"
					stroke-width="0.8"
				/>
			{/each}

			<!-- Вертикальный курсор активной ноты -->
			{#if activeNote}
				<line
					x1={activeNote.x}
					y1={activeNote.y - 24}
					x2={activeNote.x}
					y2={activeNote.y + 14}
					stroke={activeNote.color}
					stroke-width="1.6"
					stroke-dasharray="2.5,2"
				/>
				<circle
					cx={activeNote.x}
					cy={activeNote.y}
					r="8.5"
					fill="none"
					stroke={activeNote.color}
					stroke-width="1.5"
				/>
			{/if}

			<!-- Все 57 нот партитуры -->
			{#each renderedNotes as n}
				{#if n.hasLedger}
					<line
						x1={n.x - 7}
						y1={n.ledgerY}
						x2={n.x + 7}
						y2={n.ledgerY}
						stroke="var(--w-text-muted)"
						stroke-width="1"
					/>
				{/if}

				{#if n.hasSharp}
					<text
						x={n.x - 9.5}
						y={n.y + 3}
						fill={n.sharpColor}
						font-size="10"
						font-weight="700"
					>
						♯
					</text>
				{/if}

				<line
					x1={n.x + 3.6}
					y1={n.y}
					x2={n.x + 3.6}
					y2={n.y - 17}
					stroke={n.stemColor}
					stroke-width="1.2"
				/>

				<ellipse
					cx={n.x}
					cy={n.y}
					rx="4.2"
					ry="3"
					transform="rotate(-18 {n.x} {n.y})"
					fill={n.headFill}
					stroke={n.headStroke}
					stroke-width="1.2"
				/>
			{/each}

			<!-- Разделитель между нотным станом и гистограммой -->
			<line
				x1="14"
				y1="136"
				x2="564"
				y2="136"
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<text
				x="290"
				y="151"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.2"
				font-weight="700"
			>
				«Спектр» мелодии: частота появления каждой ноты (от красного к фиолетовому)
			</text>

			<!-- Сетка гистограммы -->
			{#each HIST_GRID as g}
				<line
					x1="64"
					y1={g.y}
					x2="546"
					y2={g.y}
					stroke="var(--w-border-subtle)"
					stroke-width="0.8"
					stroke-dasharray="2.5,2.5"
				/>
				<text
					x="57"
					y={g.y + 3}
					text-anchor="end"
					fill="var(--w-text-dim)"
					font-size="7.8"
				>
					{g.val}
				</text>
			{/each}

			<!-- Базовая ось X гистограммы -->
			<line
				x1="64"
				y1="260"
				x2="546"
				y2="260"
				stroke="var(--w-text-muted)"
				stroke-width="1.2"
			/>

			<text
				x="26"
				y="215"
				text-anchor="middle"
				fill="var(--w-text-dim)"
				font-size="8"
				transform="rotate(-90, 26, 215)"
			>
				Повторы
			</text>

			<!-- Столбики гистограммы -->
			{#each histogram as bar}
				<rect
					x={bar.x}
					y="168"
					width="56"
					height="92"
					rx="4"
					fill="rgba(255, 255, 255, 0.02)"
					stroke="var(--w-border-subtle)"
					stroke-width="0.7"
				/>

				{#if bar.count > 0}
					<rect
						x={bar.x}
						y={bar.barY}
						width="56"
						height={bar.barHeight}
						rx="4"
						fill={bar.color}
						opacity="0.88"
					/>
				{/if}

				<text
					x={bar.cx}
					y={bar.barY - 5}
					text-anchor="middle"
					fill={bar.valFill}
					font-size="9.5"
					font-weight="700"
				>
					{bar.count}
				</text>

				{#if bar.isPeak}
					<text
						x={bar.cx}
						y="163"
						text-anchor="middle"
						fill="var(--w-accent)"
						font-size="7.6"
						font-weight="700"
					>
						▼ пик «спектра»
					</text>
				{/if}

				<text
					x={bar.cx}
					y="273"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="8.5"
					font-weight="700"
				>
					{bar.label} ({bar.sub})
				</text>
				<text
					x={bar.cx}
					y="285"
					text-anchor="middle"
					fill="var(--w-text-dim)"
					font-size="7.6"
				>
					{bar.freq}
				</text>
			{/each}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{footerSummary.title}.</b> {footerSummary.text}
		</div>
	</div>
</div>
