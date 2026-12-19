<script>
	import '#lib/styles/widget.scss';

	// 5 струн гуслей: от длинной расслабленной (красной) до короткой тугой (фиолетовой)
	// threshold — минимальная энергия щипка (в условных единицах, пропорционально частоте)
	const STRINGS = Array(
		{
			id: 'A3',
			label: 'Ля (малой)',
			freq: '220 Гц',
			color: '#ef4444',
			y: 44,
			x1: 58,
			x2: 356,
			thickness: 3.0,
			threshold: 22,
			zone: 'Низкие частоты'
		},
		{
			id: 'Cs4',
			label: 'До♯ (1-й)',
			freq: '277 Гц',
			color: '#f97316',
			y: 82,
			x1: 58,
			x2: 318,
			thickness: 2.5,
			threshold: 38,
			zone: ''
		},
		{
			id: 'D4',
			label: 'Ре (1-й)',
			freq: '294 Гц',
			color: '#f59e0b',
			y: 120,
			x1: 58,
			x2: 280,
			thickness: 2.0,
			threshold: 52,
			zone: 'Середина'
		},
		{
			id: 'E4',
			label: 'Ми (1-й)',
			freq: '330 Гц',
			color: '#38bdf8',
			y: 158,
			x1: 58,
			x2: 242,
			thickness: 1.5,
			threshold: 72,
			zone: ''
		},
		{
			id: 'F4',
			label: 'Фа (1-й)',
			freq: '349 Гц',
			color: '#a855f7',
			y: 196,
			x1: 58,
			x2: 204,
			thickness: 1.1,
			threshold: 92,
			zone: 'Высокие (УФ-край)'
		}
	);

	// Три музыканта = три характерные энергии теплового движения (kT)
	const MUSICIANS = Array(
		{
			id: 'grasshopper',
			name: '🦗 Кузнечик',
			tempLabel: 'Низкая T (печь еле тёплая)',
			force: 28,
			color: '#22c55e',
			desc: 'Веса кузнечика хватает только на длинную расслабленную басовую струну. От коротких тугих струн он отскакивает без звука.'
		},
		{
			id: 'mouse',
			name: '🐭 Мышонок',
			tempLabel: 'Средняя T (красное каление)',
			force: 60,
			color: '#f59e0b',
			desc: 'Мышонок уверенно раскачивает басы и середину спектра, но самые короткие и тугие «ультрафиолетовые» струны ему не по силам.'
		},
		{
			id: 'clapton',
			name: '🎸 Эрик Клэптон',
			tempLabel: 'Высокая T (белое каление)',
			force: 100,
			color: '#a855f7',
			desc: 'Намозоленные пальцы мастера берут весь диапазон до самой короткой струны — хотя на высоких нотах усилие щипка заметно выше.'
		}
	);

	// Фрагмент мелодии «Кузнечика» для проверки исполнения каждым музыкантом (14 нот)
	const DEMO_TUNE = Array(
		'D4', 'A3', 'D4', 'A3', 'D4', 'Cs4', 'Cs4',
		'D4', 'E4', 'F4', 'F4', 'E4', 'D4', 'D4'
	);

	let musicianId = $state('mouse');
	let playing = $state(false);
	let noteIdx = $state(-1);
	let phase = $state(0);
	let soloId = $state('');
	let soloTimer = null;

	const currentMusician = $derived.by(() => {
		for (let i = 0; i < MUSICIANS.length; i += 1) {
			if (MUSICIANS[i].id === musicianId) return MUSICIANS[i];
		}
		return MUSICIANS[0];
	});

	// Непрерывная анимация колебаний активных струн
	$effect(() => {
		const anim = setInterval(() => {
			phase += 0.45;
		}, 35);
		return () => clearInterval(anim);
	});

	// Проигрывание мелодии выбранным музыкантом
	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			if (noteIdx < DEMO_TUNE.length - 1) {
				noteIdx += 1;
			} else {
				noteIdx = 0;
			}
		}, 340);
		return () => clearInterval(timer);
	});

	const targetNoteId = $derived(
		playing && noteIdx >= 0 ? DEMO_TUNE[noteIdx] : soloId
	);

	// Расчёт геометрии, амплитуды вибрации и индикаторов порога для каждой из 5 струн
	const renderedStrings = $derived.by(() => {
		const list = Array();
		const force = currentMusician.force;

		for (let i = 0; i < STRINGS.length; i += 1) {
			const s = STRINGS[i];
			const canPlay = force >= s.threshold;
			const isTargeted = targetNoteId === s.id;
			// Если мелодия не запущена и нет одиночного щипка — показывают постоянный «тепловой гул» доступных струн
			const isIdleChorus = !playing && !soloId && canPlay;
			const isVibrating = canPlay && (isTargeted || isIdleChorus);
			const isBlockedHit = !canPlay && isTargeted;

			const midX = (s.x1 + s.x2) / 2;
			const excess = canPlay ? (force - s.threshold + 18) / 80 : 0;
			const baseAmp = isTargeted ? 11 : 4.5;
			const amp = isVibrating ? Math.min(13, baseAmp * (0.6 + excess * 0.5)) : 0;
			const dy = isVibrating ? Math.sin(phase * (1 + i * 0.35)) * amp : isBlockedHit ? 1.4 : 0;

			// Кривая струны через квадратичную кривую Безье
			const pathD = `M ${s.x1} ${s.y} Q ${midX} ${s.y + dy} ${s.x2} ${s.y}`;

			// Шкала порога hν справа (x от 405 до 545, ширина 140)
			const barX = 405;
			const thresholdWidth = (s.threshold / 105) * 135;
			const forceX = barX + (force / 105) * 135;

			list.push({
				id: s.id,
				label: s.label,
				freq: s.freq,
				color: s.color,
				y: s.y,
				x1: s.x1,
				x2: s.x2,
				midX,
				thickness: s.thickness,
				threshold: s.threshold,
				zone: s.zone,
				canPlay,
				isVibrating,
				isBlockedHit,
				pathD,
				strokeColor: canPlay ? s.color : 'var(--w-text-dim)',
				strokeOpacity: canPlay ? (isTargeted ? 1 : 0.78) : 0.38,
				barX,
				thresholdWidth,
				forceX,
				statusText: canPlay ? 'Звучит' : 'Молчит (не хватает сил)'
			});
		}
		return list;
	});

	const activeCount = $derived.by(() => {
		let count = 0;
		for (let i = 0; i < renderedStrings.length; i += 1) {
			if (renderedStrings[i].canPlay) count += 1;
		}
		return count;
	});

	function selectMusician(id) {
		musicianId = id;
		soloId = '';
	}

	function togglePlay() {
		if (playing) {
			playing = false;
			noteIdx = -1;
		} else {
			soloId = '';
			noteIdx = 0;
			playing = true;
		}
	}

	function pluckString(id) {
		playing = false;
		noteIdx = -1;
		soloId = id;
		if (soloTimer) clearTimeout(soloTimer);
		soloTimer = setTimeout(() => {
			soloId = '';
		}, 750);
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Музыкант (температура):</span>
			{#each MUSICIANS as m}
				<button
					type="button"
					class="z-widget-btn"
					class:active={musicianId === m.id}
					onclick={() => selectMusician(m.id)}
				>
					{m.name}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<button type="button" class="z-widget-btn play-btn" onclick={togglePlay}>
				{playing ? '⏸ Остановить' : '▶ Сыграть «Кузнечика»'}
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 242"
			aria-label="Квантовые гусли: сравнение силы музыканта с порогом возбуждения струн разной длины и натяжения"
		>
			<!-- Заголовки левой и правой зон -->
			<text
				x="198"
				y="16"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9"
				font-weight="700"
			>
				Гусли (нажмите на любую струну, чтобы дёрнуть её)
			</text>

			<text
				x="475"
				y="16"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9"
				font-weight="700"
			>
				Порог первого звука (ε = hν)
			</text>

			<!-- Трапециевидный корпус гуслей -->
			<polygon
				points="36,26 378,26 220,214 36,214"
				fill="rgba(217, 119, 6, 0.08)"
				stroke="var(--w-border-control)"
				stroke-width="1.4"
			/>

			<!-- Резонаторное отверстие (голосник) -->
			<circle
				cx="126"
				cy="120"
				r="26"
				fill="var(--w-bg-panel)"
				stroke="var(--w-border-control)"
				stroke-width="1.2"
			/>
			<circle
				cx="126"
				cy="120"
				r="21"
				fill="none"
				stroke="var(--w-border-subtle)"
				stroke-width="0.8"
				stroke-dasharray="2.5,2"
			/>

			<!-- Левый порожек (колки) -->
			<rect
				x="48"
				y="32"
				width="10"
				height="176"
				rx="3"
				fill="var(--w-bg-control)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Струны и правые шкалы порога -->
			{#each renderedStrings as s}
				<!-- Ореол звучания вокруг вибрирующей струны -->
				{#if s.isVibrating}
					<path
						d={s.pathD}
						fill="none"
						stroke={s.color}
						stroke-width={s.thickness + 5}
						opacity="0.22"
						stroke-linecap="round"
					/>
				{/if}

				<!-- Сама струна -->
				<path
					d={s.pathD}
					fill="none"
					stroke={s.strokeColor}
					stroke-width={s.thickness}
					opacity={s.strokeOpacity}
					stroke-linecap="round"
				/>

				<!-- Колки слева и справа -->
				<circle cx={s.x1} cy={s.y} r="3.2" fill={s.strokeColor} />
				<circle cx={s.x2} cy={s.y} r="3.2" fill={s.strokeColor} />

				<!-- Индикатор попытки удара при проигрывании или одиночном щипке -->
				{#if s.isBlockedHit}
					<circle
						cx={s.midX}
						cy={s.y}
						r="7"
						fill="none"
						stroke="var(--w-danger)"
						stroke-width="1.3"
						stroke-dasharray="2,2"
					/>
					<text
						x={s.x2 + 10}
						y={s.y + 3}
						fill="var(--w-danger)"
						font-size="7.5"
						font-weight="700"
					>
						✕ отскок!
					</text>
				{:else if s.isVibrating && (playing || soloId === s.id)}
					<text
						x={s.x2 + 10}
						y={s.y + 3}
						fill={s.color}
						font-size="8"
						font-weight="700"
					>
						♪ звучит!
					</text>
				{/if}

				<!-- Невидимая широкая зона клика по струне -->
				<!-- svelte-ignore a11y_click_events_have_key_events -->
				<!-- svelte-ignore a11y_no_static_element_interactions -->
				<rect
					x="44"
					y={s.y - 14}
					width="326"
					height="28"
					fill="transparent"
					style="cursor: pointer"
					onclick={() => pluckString(s.id)}
				/>

				<!-- Правая панель: шкала минимальной энергии щипка ε = hν -->
				<text
					x={s.barX}
					y={s.y - 6}
					fill={s.canPlay ? s.color : 'var(--w-text-muted)'}
					font-size="8"
					font-weight="700"
				>
					{s.label} — {s.freq}
				</text>

				<rect
					x={s.barX}
					y={s.y - 2}
					width="135"
					height="8"
					rx="4"
					fill="var(--w-bg-control)"
					stroke="var(--w-border-subtle)"
					stroke-width="0.7"
				/>

				<rect
					x={s.barX}
					y={s.y - 2}
					width={s.thresholdWidth}
					height="8"
					rx="4"
					fill={s.canPlay ? s.color : 'var(--w-text-dim)'}
					opacity={s.canPlay ? 0.85 : 0.45}
				/>

				<!-- Вертикальная линия силы текущего музыканта -->
				<line
					x1={s.forceX}
					y1={s.y - 5}
					x2={s.forceX}
					y2={s.y + 9}
					stroke={currentMusician.color}
					stroke-width="1.8"
				/>
			{/each}

			<!-- Подписи крайних зон гуслей -->
			<text x="64" y="36" fill="var(--w-text-dim)" font-size="7">
				Длинная и расслабленная (бас)
			</text>
			<text x="64" y="209" fill="var(--w-text-dim)" font-size="7">
				Короткая и тугая («ультрафиолет»)
			</text>

			<!-- Легенда вертикальной черты силы музыканта -->
			<line
				x1="405"
				y1="224"
				x2="405"
				y2="234"
				stroke={currentMusician.color}
				stroke-width="2"
			/>
			<text x="412" y="232" fill="var(--w-text-muted)" font-size="7.6">
				Сила щипка: {currentMusician.name} ({currentMusician.tempLabel})
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{currentMusician.name} — доступно {activeCount} из 5 струн.</b>
			{currentMusician.desc}
		</div>
	</div>
</div>
