<script>
	import '#lib/styles/widget.scss';

	let medium = $state('dino'); // 'dino' | 'steel' | 'rigid'
	let progress = $state(0); // 0..100 (% времени от момента укуса / вылета фотона)
	let playing = $state(false);

	const media = [
		{
			id: 'dino',
			label: 'Нерв динозавра (~40 м/с)',
			speedFactor: 0.65,
			color: '#f59e0b',
			title: 'Медленная волна (нервный импульс / мягкий материал)',
			text: 'Хвост уже получил импульс и дёрнулся, но волна-курьер ещё только ползёт по спине и длинной шее. Голова пребывает в полном неведении!'
		},
		{
			id: 'steel',
			label: 'Звук в стали (~5 км/с)',
			speedFactor: 1.4,
			color: '#38bdf8',
			title: 'Упругая волна в стенке коробки Эйнштейна',
			text: 'Даже в прочной стали импульс от вылетевшего слева фотона бежит в 60 000 раз медленнее света. Пока волна сжатия не дойдёт до правого края, правая стенка стоит на месте.'
		},
		{
			id: 'rigid',
			label: 'Абсолютно твёрдое тело (миф)',
			speedFactor: 999,
			color: '#ef4444',
			title: 'Идеализация из учебников (бесконечная скорость звука)',
			text: 'В реальности таких тел не существует: здесь левый и правый края сдвигаются в одну и ту же долю секунды, словно сигнал передался мгновенно.'
		}
	];

	const currentMedium = $derived(media.find((m) => m.id === medium) ?? media[0]);

	// Координата фронта волны (от x = 52 на кончике хвоста до x = 505 на голове)
	const xStart = 52;
	const xEnd = 505;
	const span = xEnd - xStart;

	const waveX = $derived.by(() => {
		if (medium === 'rigid') return progress > 0 ? xEnd : xStart;
		const traveled = Math.min(1, (progress / 100) * currentMedium.speedFactor);
		return xStart + traveled * span;
	});

	const arrived = $derived(progress > 0 && waveX >= xEnd - 1);

	// Цепочка из 16 узлов вдоль тела динозавра (от хвоста к голове)
	const baseNodes = [
		{ x: 52, y: 164 },
		{ x: 82, y: 168 },
		{ x: 112, y: 166 },
		{ x: 142, y: 158 },
		{ x: 172, y: 146 },
		{ x: 202, y: 136 },
		{ x: 232, y: 132 },
		{ x: 262, y: 132 },
		{ x: 292, y: 135 },
		{ x: 322, y: 134 },
		{ x: 350, y: 124 },
		{ x: 378, y: 108 },
		{ x: 406, y: 90 },
		{ x: 434, y: 74 },
		{ x: 464, y: 63 },
		{ x: 502, y: 58 }
	];

	// Вычисляем смещение каждого узла при прохождении волны сжатия
	const animatedNodes = $derived.by(() => {
		return baseNodes.map((pt, idx) => {
			if (progress === 0) {
				return { ...pt, dx: 0, active: false, passed: false };
			}
			if (medium === 'rigid') {
				const shift = (progress / 100) * 14;
				return { ...pt, dx: shift, active: true, passed: true };
			}
			const dist = pt.x - waveX;
			// Узлы позади фронта уже сдвинулись; прямо на фронте — пик сжатия
			const passed = dist <= 0;
			const onFront = Math.abs(dist) < 26;
			const dx = passed ? 10 + (onFront ? 5 * Math.cos((dist / 26) * (Math.PI / 2)) : 0) : 0;
			return {
				...pt,
				dx,
				active: onFront,
				passed
			};
		});
	});

	// Сдвиг всего силуэта после того, как импульс дошёл до головы
	const bodyShift = $derived.by(() => {
		if (progress === 0) return 0;
		if (medium === 'rigid') return (progress / 100) * 14;
		if (!arrived) return 0;
		return Math.min(14, ((waveX - xEnd) / 60) * 14 + 4);
	});

	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			if (progress >= 100) {
				playing = false;
			} else {
				progress = Math.min(100, progress + 1.5);
			}
		}, 30);
		return () => clearInterval(timer);
	});

	function triggerPulse() {
		if (progress >= 100) progress = 0;
		playing = true;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn play-btn"
				onclick={() => (playing ? (playing = false) : triggerPulse())}
			>
				{playing ? '⏸ Пауза' : progress >= 100 ? '↻ Повторить импульс' : '▶ Пустить импульс'}
			</button>
		</div>

		<div class="z-widget-group">
			{#each media as m}
				<button
					type="button"
					class="z-widget-btn"
					class:active={medium === m.id && m.id !== 'rigid'}
					class:active-err={medium === m.id && m.id === 'rigid'}
					onclick={() => {
						medium = m.id;
						progress = 0;
						playing = true;
					}}
				>
					{m.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Время t:</span>
			<input
				type="range"
				min="0"
				max="100"
				step="1"
				bind:value={progress}
				oninput={() => (playing = false)}
				aria-label="Ход времени распространения волны"
			/>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 235"
			aria-label="Распространение механической волны от хвоста к голове зауропода"
		>
			<defs>
				<marker
					id="arrow-courier"
					viewBox="0 0 10 10"
					refX="7"
					refY="5"
					markerWidth="6"
					markerHeight="6"
					orient="auto-start-reverse"
				>
					<path d="M 0 1 L 10 5 L 0 9 z" fill={currentMedium.color} />
				</marker>
			</defs>

			<!-- Сетка-линейка для оценки сдвига -->
			<line x1="52" y1="212" x2="535" y2="212" stroke="var(--w-border-control)" stroke-width="1" />
			<line x1="52" y1="30" x2="52" y2="216" stroke="var(--w-border-control)" stroke-dasharray="3 3" />
			<line x1="505" y1="30" x2="505" y2="216" stroke="var(--w-border-control)" stroke-dasharray="3 3" />
			<text x="52" y="226" text-anchor="middle" fill="var(--w-text-dim)" font-size="8.2">
				Левый край (хвост)
			</text>
			<text x="505" y="226" text-anchor="middle" fill="var(--w-text-dim)" font-size="8.2">
				Правый край (голова)
			</text>

			<!-- Силуэт травоядного динозавра (зауропода) головой направо -->
			<g transform="translate({bodyShift}, 0)">
				<path
					d="M 46 164
					   C 85 162, 130 144, 175 122
					   C 210 105, 255 102, 295 108
					   C 332 113, 368 95, 405 70
					   C 435 50, 465 42, 494 42
					   C 514 42, 526 50, 524 60
					   C 522 69, 506 72, 488 72
					   C 462 72, 434 95, 402 126
					   C 375 152, 345 165, 326 168
					   L 326 208 L 304 208 L 302 172
					   L 282 172 L 280 208 L 260 208 L 258 171
					   C 238 172, 218 172, 200 170
					   L 198 208 L 178 208 L 176 168
					   L 158 167 L 156 208 L 136 208 L 134 166
					   C 102 174, 72 174, 46 164 Z"
					fill="rgba(243, 239, 230, 0.06)"
					stroke="var(--w-text-muted)"
					stroke-width="1.6"
				/>

				<!-- Глаз динозавра (меняется, когда новость дошла до головы) -->
				{#if arrived}
					<circle cx="506" cy="54" r="4.2" fill="var(--w-accent-err)" />
					<circle cx="507" cy="54" r="1.5" fill="#fff" />
				{:else}
					<circle cx="506" cy="54" r="2.8" fill="var(--w-text-muted)" />
				{/if}
			</g>

			<!-- Внешний импульс / фотон слева -->
			{#if progress > 0}
				<g transform="translate(0, 164)">
					<path
						d="M 10 0 Q 17 -8 24 0 T 38 0 T 48 0"
						fill="none"
						stroke={currentMedium.color}
						stroke-width="2.2"
						marker-end="url(#arrow-courier)"
					/>
					<text x="10" y="-12" fill={currentMedium.color} font-size="8.6" font-weight="700">
						Толчок!
					</text>
				</g>
			{/if}

			<!-- Линия связи между узлами -->
			<polyline
				points={animatedNodes.map((n) => `${(n.x + n.dx).toFixed(1)},${n.y}`).join(' ')}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1.4"
				stroke-dasharray="3 2"
			/>

			<!-- Узлы-атомы / нервные окончания внутри силуэта -->
			{#each animatedNodes as node}
				<circle
					cx={node.x + node.dx}
					cy={node.y}
					r={node.active ? '5.4' : '3.4'}
					fill={node.active
						? currentMedium.color
						: node.passed
							? 'var(--w-text-main)'
							: 'var(--w-text-dim)'}
				/>
			{/each}

			<!-- Вертикальный маркер фронта «волны-курьера» -->
			{#if progress > 0 && medium !== 'rigid' && !arrived}
				<line
					x1={waveX}
					y1="38"
					x2={waveX}
					y2="195"
					stroke={currentMedium.color}
					stroke-width="1.8"
					stroke-dasharray="4 3"
				/>
				<rect
					x={waveX - 46}
					y="20"
					width="92"
					height="17"
					rx="4"
					fill="var(--w-bg-card)"
					stroke={currentMedium.color}
					stroke-width="1"
				/>
				<text
					x={waveX}
					y="31.5"
					text-anchor="middle"
					fill={currentMedium.color}
					font-size="8.4"
					font-weight="700"
				>
					Волна-курьер →
				</text>
			{/if}

			<!-- Статус-облачко над головой динозавра -->
			<g transform="translate({475 + bodyShift}, 16)">
				{#if progress === 0}
					<text x="28" y="14" text-anchor="middle" fill="var(--w-text-muted)" font-size="8.6">
						Всё спокойно...
					</text>
				{:else if !arrived}
					<rect
						x="-26"
						y="0"
						width="112"
						height="19"
						rx="4"
						fill="var(--w-bg-card)"
						stroke="var(--w-border-control)"
					/>
					<text x="30" y="12.5" text-anchor="middle" fill="var(--w-text-body)" font-size="8.4">
						Ещё не в курсе! 🦒
					</text>
				{:else}
					<rect
						x="-26"
						y="0"
						width="112"
						height="19"
						rx="4"
						fill="var(--w-accent-err)"
					/>
					<text x="30" y="12.5" text-anchor="middle" fill="#fff" font-size="8.6" font-weight="700">
						Ой! Дошло! ⚡
					</text>
				{/if}
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{currentMedium.title}.</b> {currentMedium.text}
		</div>
	</div>
</div>
