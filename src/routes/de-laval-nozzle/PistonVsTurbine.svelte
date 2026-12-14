<script>
	import '#lib/styles/widget.scss';

	let mode = $state('compare'); // 'compare' | 'laval'
	let rpmPercent = $state(45); // 15..100 (% от рабочих оборотов турбины)
	let flexibleShaft = $state(true);
	let playing = $state(true);
	let angle = $state(0);

	// Скорость вращения для анимации
	const omega = $derived(0.025 + (rpmPercent / 100) * 0.11);

	// Параметры кривошипно-шатунного механизма (слева)
	const crankCx = 110;
	const crankCy = 165;
	const crankR = 34;
	const rodLen = 78;

	const pinX = $derived(crankCx + crankR * Math.sin(angle));
	const pinY = $derived(crankCy - crankR * Math.cos(angle));
	const pistonY = $derived(
		pinY - Math.sqrt(Math.max(1, rodLen * rodLen - Math.pow(pinX - crankCx, 2)))
	);

	// Мгновенная скорость поршня (нормированная -1..1) и перегрузка в мёртвых точках
	const pistonVel = $derived(Math.sin(angle));
	const isDeadCenter = $derived(Math.abs(Math.sin(angle)) < 0.18);

	// Параметры турбины (справа)
	const turbCx = 435;
	const turbCy = 135;
	const turbAngleDeg = $derived(((angle * 180) / Math.PI) * 3.2);

	// Критическая частота вала (в районе 52–62% шкалы)
	const critDist = $derived(Math.abs(rpmPercent - 56));
	const inCritZone = $derived(critDist < 7);

	// Амплитуда биения вала турбины
	const shaftWobble = $derived.by(() => {
		if (rpmPercent < 48) {
			return (rpmPercent / 48) * 2.5;
		}
		if (inCritZone) {
			return flexibleShaft ? 5.5 : 14;
		}
		// После прохождения критической точки гибкий вал самоцентрируется!
		return flexibleShaft ? 0.6 : 16;
	});

	const wobbleX = $derived(Math.cos(angle * 3.2) * shaftWobble);
	const wobbleY = $derived(Math.sin(angle * 3.2) * shaftWobble);

	const bladeIndices =[0, 72, 144, 216, 288]; // 5 лопаток турбины

	// История скоростей для мини-графика в центре
	let history = $state([]);

	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			angle = (angle + omega) % (Math.PI * 200);
			const nextEntry = {
				piston: Math.sin(angle),
				turbine: 0.35 + (rpmPercent / 100) * 0.55
			};
			history = [...history.slice(-79), nextEntry];
		}, 30);
		return () => clearInterval(timer);
	});

	const pistonWavePath = $derived.by(() => {
		if (history.length < 2) return '';
		return history
			.map((pt, i) => {
				const x = 212 + (i / 80) * 135;
				const y = 135 - pt.piston * 38;
				return `${i === 0 ? 'M' : 'L'} ${x.toFixed(1)} ${y.toFixed(1)}`;
			})
			.join(' ');
	});

	const turbineWavePath = $derived.by(() => {
		if (history.length < 2) return '';
		return history
			.map((pt, i) => {
				const x = 212 + (i / 80) * 135;
				const y = 135 - pt.turbine * 38;
				return `${i === 0 ? 'M' : 'L'} ${x.toFixed(1)} ${y.toFixed(1)}`;
			})
			.join(' ');
	});

	const footerSummary = $derived.by(() => {
		if (!flexibleShaft && rpmPercent >= 52) {
			return {
				title: 'Авария жёсткого вала на высоких оборотах!',
				text: 'Без гибкого вала де Лаваля дисбаланс ротора после критической отметки раскачивает опоры до разрушения. Именно поэтому ранние турбины не могли раскрутиться до скорости паровой струи.'
			};
		}
		if (inCritZone) {
			return {
				title: 'Прохождение критической скорости вала',
				text: 'Тонкий гибкий вал де Лаваля слегка прогибается в резонансе, позволяя диску найти ось вокруг истинного центра масс. Поддайте оборотов выше 65%, чтобы увидеть самоуспокоение!'
			};
		}
		if (rpmPercent > 65) {
			return {
				title: 'Сверхкритический режим Лаваля (30 000+ об/мин)',
				text: 'Ротор самоцентрировался и вращается ровно, как волчок. Тем временем поршень слева продолжает бессмысленно разгоняться и тормозить в мёртвых точках дважды за каждый оборот.'
			};
		}
		return {
			title: 'Возвратно-поступательный тупик против чистого вращения',
			text: 'Поршень Уатта тратит львиную долю сил на собственный разгон и остановку (синяя синусоида). Турбина сразу превращает энергию пара в ровное вращение (оранжевая линия).'
		};
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn play-btn"
				onclick={() => (playing = !playing)}
			>
				{playing ? '⏸ Пауза' : '▶ Пуск'}
			</button>
		</div>

		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={flexibleShaft}
				onclick={() => (flexibleShaft = true)}
			>
				Гибкий вал Лаваля
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active-err={!flexibleShaft}
				onclick={() => (flexibleShaft = false)}
			>
				Обычный жёсткий вал
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Обороты:</span>
			<input
				type="range"
				min="15"
				max="100"
				step="1"
				bind:value={rpmPercent}
				aria-label="Обороты турбины"
			/>
			<span class="z-widget-val">{Math.round(rpmPercent * 320)} об/мин</span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 250"
			aria-label="Сравнение кривошипно-шатунного механизма и турбины с гибким валом"
		>
			<!-- ЛЕВАЯ ЧАСТЬ: Паровая машина с кривошипом -->
			<text x="110" y="22" text-anchor="middle" fill="var(--w-text-main)" font-size="9.5" font-weight="700">
				Поршень Уатта (кривошип)
			</text>

			<!-- Цилиндр -->
			<rect
				x="84"
				y="36"
				width="52"
				height="84"
				rx="3"
				fill="rgba(56, 189, 248, 0.06)"
				stroke="var(--w-text-muted)"
				stroke-width="1.6"
			/>

			<!-- Мёртвые точки (подсветка при остановке поршня) -->
			<line
				x1="78"
				y1="53"
				x2="142"
				y2="53"
				stroke={isDeadCenter && pistonVel >= 0 ? '#ef4444' : 'var(--w-border-control)'}
				stroke-width={isDeadCenter && pistonVel >= 0 ? '2' : '1'}
				stroke-dasharray="3 2"
			/>
			<line
				x1="78"
				y1="121"
				x2="142"
				y2="121"
				stroke={isDeadCenter && pistonVel < 0 ? '#ef4444' : 'var(--w-border-control)'}
				stroke-width={isDeadCenter && pistonVel < 0 ? '2' : '1'}
				stroke-dasharray="3 2"
			/>

			<!-- Поршень -->
			<rect
				x="86"
				y={pistonY - 9}
				width="48"
				height="18"
				rx="2"
				fill={isDeadCenter ? '#ef4444' : '#38bdf8'}
			/>

			<!-- Траектория кривошипа -->
			<circle
				cx={crankCx}
				cy={crankCy}
				r={crankR}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1.4"
				stroke-dasharray="3 3"
			/>

			<!-- Шатун и кривошип -->
			<line
				x1={crankCx}
				y1={pistonY}
				x2={pinX}
				y2={pinY}
				stroke="var(--w-text-body)"
				stroke-width="3.2"
				stroke-linecap="round"
			/>
			<line
				x1={crankCx}
				y1={crankCy}
				x2={pinX}
				y2={pinY}
				stroke="var(--w-text-main)"
				stroke-width="4"
				stroke-linecap="round"
			/>
			<circle cx={crankCx} cy={crankCy} r="5" fill="var(--w-text-main)" />
			<circle cx={pinX} cy={pinY} r="4" fill="#38bdf8" />

			<!-- Индикатор мёртвой точки -->
			<text
				x="110"
				y="224"
				text-anchor="middle"
				fill={isDeadCenter ? '#ef4444' : 'var(--w-text-dim)'}
				font-size="8.4"
				font-weight={isDeadCenter ? '700' : '400'}
			>
				{isDeadCenter ? '⚠ Мёртвая точка: V = 0!' : 'Разгон ↔ торможение металла'}
			</text>

			<!-- ЦЕНТРАЛЬНАЯ ЧАСТЬ: Осциллограмма скорости -->
			<text x="280" y="22" text-anchor="middle" fill="var(--w-text-main)" font-size="9.5" font-weight="700">
				График скорости
			</text>
			<rect
				x="208"
				y="78"
				width="144"
				height="114"
				rx="5"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
			/>
			<line x1="212" y1="135" x2="348" y2="135" stroke="var(--w-border-control)" stroke-dasharray="2 2" />

			{#if pistonWavePath}
				<path d={pistonWavePath} fill="none" stroke="#38bdf8" stroke-width="1.8" />
			{/if}
			{#if turbineWavePath}
				<path d={turbineWavePath} fill="none" stroke="#f59e0b" stroke-width="2.2" />
			{/if}

			<text x="214" y="91" fill="#f59e0b" font-size="7.8" font-weight="700">
				— Лопатка турбины (ровно)
			</text>
			<text x="214" y="184" fill="#38bdf8" font-size="7.8" font-weight="700">
				— Поршень (туда-сюда)
			</text>

			<!-- ПРАВАЯ ЧАСТЬ: Турбина де Лаваля -->
			<text x="455" y="22" text-anchor="middle" fill="var(--w-text-main)" font-size="9.5" font-weight="700">
				Турбина де Лаваля
			</text>

			<!-- Струя пара, бьющая в лопатки -->
			<path
				d="M 368 62 L 415 88"
				stroke="#38bdf8"
				stroke-width="4"
				stroke-linecap="round"
				opacity="0.75"
			/>
			<polygon points="419,90 408,90 413,81" fill="#38bdf8" />
			<text x="382" y="54" fill="#38bdf8" font-size="8.2" font-weight="700">
				Струя пара
			</text>

			<!-- Вращающийся диск и лопатки (смещаются на shaftWobble при биении вала) -->
			<g transform="translate({455 + wobbleX}, {135 + wobbleY})">
				<g transform="rotate({turbAngleDeg})">
					<circle
						cx="0"
						cy="0"
						r="54"
						fill="rgba(245, 158, 11, 0.08)"
						stroke="var(--w-text-muted)"
						stroke-width="1.5"
					/>
					{#each bladeIndices as deg}
						<g transform="rotate({deg})">
							<path
								d="M 0 -54 Q 6 -63 0 -70 Q -5 -63 0 -54 Z"
								fill="#f59e0b"
							/>
						</g>
					{/each}
					<circle cx="0" cy="0" r="24" fill="var(--w-bg-card)" stroke="#f59e0b" stroke-width="1.6" />
					<!-- Метка лёгкого дисбаланса на диске -->
					<circle cx="15" cy="0" r="3" fill="#ef4444" />
				</g>

				<!-- Вал в центре -->
				<circle
					cx="0"
					cy="0"
					r={flexibleShaft ? '4.5' : '9'}
					fill={shaftWobble > 8 ? '#ef4444' : 'var(--w-text-main)'}
				/>
			</g>

			<!-- Статус вибрации вала -->
			<text
				x="455"
				y="224"
				text-anchor="middle"
				fill={shaftWobble > 8 ? '#ef4444' : shaftWobble < 1.5 && rpmPercent > 65 ? '#22c55e' : 'var(--w-text-dim)'}
				font-size="8.4"
				font-weight="700"
			>
				{#if shaftWobble > 8}
					⚠ Опасный резонанс вала!
				{:else if shaftWobble < 1.5 && rpmPercent > 65}
					✓ Вал самоцентрировался
				{:else}
					Биение оси: {shaftWobble.toFixed(1)} мм
				{/if}
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{footerSummary.title}.</b> {footerSummary.text}
		</div>
	</div>
</div>
