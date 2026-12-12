<script>
	import '#lib/styles/widget.scss';
	import { onMount } from 'svelte';

	let progress = $state(0); // 0..1 по замкнутому циклу
	let playing = $state(true);
	let mode = $state('engine'); // 'engine' (по часовой) | 'fridge' (против часовой) | 'idle' (холостой ход)

	onMount(() => {
		let raf;
		let last = performance.now();

		const loop = (now) => {
			const dt = Math.min(0.05, (now - last) / 1000);
			last = now;
			if (playing) {
				progress = (progress + dt * 0.2) % 1;
			}
			raf = requestAnimationFrame(loop);
		};

		raf = requestAnimationFrame(loop);
		return () => cancelAnimationFrame(raf);
	});

	const GAMMA = 1.4;

	// Расчёт (V, P) на цикле Карно (V: 1.0..2.8, P: 0.4..2.3)
	const pointOnLoop = (u, currentMode) => {
		if (currentMode === 'idle') {
			const s = u < 0.5 ? u * 2 : (1 - u) * 2;
			const v = 1.1 + s * 1.6;
			const p = 1.25 / v;
			return { v, p, leg: u < 0.5 ? 1 : 3 };
		}

		const t = currentMode === 'engine' ? u : (1 - u) % 1;

		if (t < 0.25) {
			const k = t / 0.25;
			const v = 1.0 + k * 0.8;
			const p = 2.2 / v;
			return { v, p, leg: 1 };
		}
		if (t < 0.5) {
			const k = (t - 0.25) / 0.25;
			const v = 1.8 + k * 1.0;
			const p = 1.222 * Math.pow(1.8 / v, GAMMA);
			return { v, p, leg: 2 };
		}
		if (t < 0.75) {
			const k = (t - 0.5) / 0.25;
			const v = 2.8 - k * 1.244;
			const p = 1.75 / v;
			return { v, p, leg: 3 };
		}
		const k = (t - 0.75) / 0.25;
		const v = 1.556 - k * 0.556;
		const p = 1.125 * Math.pow(1.556 / v, GAMMA);
		return { v, p, leg: 4 };
	};

	const curState = $derived(pointOnLoop(progress, mode));

	// Геометрия вертикального цилиндра (x: 68..148, дно y = 216)
	// Нижняя кромка поршня pistonY ходит от 180 (V = 1.0) до 110 (V = 2.8)
	const pistonY = $derived(180 - ((curState.v - 1.0) / 1.8) * 70);

	// Подвижная дощечка жёстко связана со штоком поршня (x: 278..540, высота 172)
	const boardX = 278;
	const boardTopY = $derived(pistonY - 75); // от 35 до 105 — всегда целиком в кадре

	// Пружинный индикатор давления закреплён в нижней части цилиндра на фиксированной высоте y = 195
	const pencilY = 195;
	// Кончик карандаша ходит вправо пропорционально давлению P (от x = 305 до x = 515)
	const pencilTipX = $derived(305 + ((curState.p - 0.35) / 2.05) * 210);

	// Перевод (P, V) в локальные координаты подвижной дощечки так, чтобы карандаш всегда касался кривой
	const mapLocalX = (p) => 27 + ((p - 0.35) / 2.05) * 210;
	const mapLocalY = (v) => 90 + ((v - 1.0) / 1.8) * 70;

	// Замкнутая петля на дощечке
	const loopPath = $derived.by(() => {
		const pts = [];
		const steps = 80;
		for (let i = 0; i <= steps; i++) {
			const pt = pointOnLoop(i / steps, mode);
			pts.push(`${i === 0 ? 'M' : 'L'} ${mapLocalX(pt.p).toFixed(1)} ${mapLocalY(pt.v).toFixed(1)}`);
		}
		return pts.join(' ') + ' Z';
	});

	// Пройденный след карандаша от начала цикла до текущего положения
	const drawnTrailPath = $derived.by(() => {
		const pts = [];
		const steps = Math.max(2, Math.round(progress * 80));
		for (let i = 0; i <= steps; i++) {
			const u = (i / steps) * progress;
			const pt = pointOnLoop(u, mode);
			pts.push(`${i === 0 ? 'M' : 'L'} ${mapLocalX(pt.p).toFixed(1)} ${mapLocalY(pt.v).toFixed(1)}`);
		}
		return pts.join(' ');
	});

	// Витки пружины индикатора давления (от x = 160 до pencilTipX - 36)
	const springPath = $derived.by(() => {
		const startX = 160;
		const endX = Math.max(startX + 16, pencilTipX - 36);
		const coils = 7;
		const step = (endX - startX) / coils;
		let d = `M ${startX} ${pencilY}`;
		for (let i = 0; i < coils; i++) {
			const x1 = startX + (i + 0.25) * step;
			const x2 = startX + (i + 0.75) * step;
			const x3 = startX + (i + 1) * step;
			d += ` L ${x1.toFixed(1)} ${pencilY - 5} L ${x2.toFixed(1)} ${pencilY + 5} L ${x3.toFixed(1)} ${pencilY}`;
		}
		return d;
	});

	const statusInfo = $derived.by(() => {
		if (mode === 'idle') {
			return {
				title: 'Холостой ход (без перепада температур)',
				desc: 'Поршень просто гоняет газ туда-сюда: карандаш чертит одну и ту же линию в обе стороны, площадь петли равна нулю.'
			};
		}
		if (mode === 'engine') {
			const names = {
				1: '1. Изотермическое расширение (подвод тепла Q₁)',
				2: '2. Адиабатное расширение (поршень идёт вверх, газ остывает)',
				3: '3. Изотермическое сжатие (сброс тепла Q₂ в холодильник)',
				4: '4. Адиабатное сжатие (поршень давит вниз, газ греется)'
			};
			return {
				title: names[curState.leg],
				desc: 'Поршень поднимает дощечку (ось V), а давление толкает карандаш вправо (ось P) — на карте вычерчивается замкнутая петля полезной работы.'
			};
		}
		const revNames = {
			4: '1. Адиабатное расширение (газ резко остывает)',
			3: '2. Изотермическое расширение (забираем тепло из холодной камеры)',
			2: '3. Адиабатное сжатие (сжимаем и нагреваем газ)',
			1: '4. Изотермическое сжатие (отдаём тепло наружу)'
		};
		return {
			title: revNames[curState.leg],
			desc: 'Режим холодильника: цикл обходится в обратную сторону, перекачивая тепло от холодного тела к горячему.'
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
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'engine'}
				onclick={() => (mode = 'engine')}
			>
				Двигатель
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'fridge'}
				onclick={() => (mode = 'fridge')}
			>
				Холодильник
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'idle'}
				onclick={() => (mode = 'idle')}
			>
				Холостой ход
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 600 285"
			aria-label="Механический самописец Уатта, вычерчивающий диаграмму объём-давление"
		>
			<!-- 1. Подвижная бумажная дощечка (справа, ходит вверх-вниз вместе с поршнем) -->
			<g transform={`translate(${boardX}, ${boardTopY})`}>
				<rect
					x="0"
					y="0"
					width="262"
					height="172"
					rx="5"
					fill="var(--w-bg-card)"
					stroke="var(--w-border-control)"
					stroke-width="1.8"
				/>

				<!-- Координатные оси прямо на дощечке: P вправо, V вниз -->
				<line x1="20" y1="26" x2="245" y2="26" stroke="var(--w-text-dim)" stroke-width="1.3" />
				<line x1="20" y1="26" x2="20" y2="164" stroke="var(--w-text-dim)" stroke-width="1.3" />

				<text x="135" y="17" text-anchor="middle" fill="var(--w-text-muted)" font-size="9.5" font-weight="600">
					Давление P (ход пружины) →
				</text>
				<text
					x="11"
					y="96"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="9.5"
					font-weight="600"
					transform="rotate(-90 11 96)"
				>
					← Объём V (ход поршня)
				</text>

				<!-- Тонкий контур полного цикла и заливка площади работы -->
				<path
					d={loopPath}
					fill={
						mode === 'idle'
							? 'none'
							: mode === 'engine'
								? 'rgba(245, 158, 11, 0.14)'
								: 'rgba(56, 189, 248, 0.14)'
					}
					stroke="var(--w-border-control)"
					stroke-width="1.2"
					stroke-dasharray="3 3"
				/>

				<!-- Живой след, который вычерчивает карандаш -->
				<path
					d={drawnTrailPath}
					fill="none"
					stroke={mode === 'fridge' ? 'var(--w-accent-cold)' : 'var(--w-accent)'}
					stroke-width="2.4"
				/>

				<!-- Подпись площади внутри петли -->
				{#if mode !== 'idle'}
					<text
						x="112"
						y="114"
						text-anchor="middle"
						fill="var(--w-text-main)"
						font-size="9"
						font-weight="600"
					>
						Площадь = Работа A
					</text>
				{:else}
					<text x="128" y="114" text-anchor="middle" fill="var(--w-text-dim)" font-size="9">
						Петля схлопнулась (A = 0)
					</text>
				{/if}
			</g>

			<!-- 2. Жёсткая тяга от штока поршня к подвижной дощечке -->
			<line
				x1="108"
				y1={pistonY - 14}
				x2="108"
				y2={pistonY - 52}
				stroke="var(--w-text-main)"
				stroke-width="4"
			/>
			<path
				d={`M 108 ${pistonY - 52} L ${boardX} ${pistonY - 52}`}
				fill="none"
				stroke="var(--w-text-muted)"
				stroke-width="2.5"
			/>
			<circle cx="108" cy={pistonY - 52} r="3.5" fill="var(--w-accent)" />
			<text x="192" y={pistonY - 58} text-anchor="middle" fill="var(--w-text-muted)" font-size="8.5">
				Тяга к дощечке (передаёт V)
			</text>

			<!-- 3. Рабочий газ внутри вертикального цилиндра -->
			<rect
				x="69"
				y={pistonY}
				width="78"
				height={216 - pistonY}
				fill={mode === 'fridge' ? 'rgba(56, 189, 248, 0.24)' : 'rgba(239, 68, 68, 0.24)'}
			/>

			<!-- Стенки главного цилиндра (с отводом справа к индикатору давления) -->
			<path
				d="M 68 74 L 68 217 L 148 217 L 148 202 M 148 188 L 148 74"
				fill="none"
				stroke="var(--w-text-body)"
				stroke-width="3"
			/>

			<!-- Рабочий поршень -->
			<rect
				x="69"
				y={pistonY - 14}
				width="78"
				height="14"
				rx="2"
				fill="var(--w-text-muted)"
				stroke="var(--w-text-main)"
				stroke-width="1.3"
			/>
			<text x="58" y={pistonY - 4} text-anchor="end" fill="var(--w-text-main)" font-size="9">
				Поршень
			</text>

			<!-- 4. Горизонтальный цилиндрик индикатора давления с пружиной и карандашом -->
			<rect
				x="148"
				y={pencilY - 8}
				width="86"
				height="16"
				rx="2"
				fill="var(--w-bg-card)"
				stroke="var(--w-text-muted)"
				stroke-width="1.5"
			/>
			<!-- Пружина внутри индикатора -->
			<path d={springPath} fill="none" stroke="var(--w-accent-cold)" stroke-width="1.5" />

			<!-- Поршенёк индикатора и стержень карандаша -->
			<rect
				x={pencilTipX - 36}
				y={pencilY - 6}
				width="8"
				height="12"
				fill="var(--w-text-main)"
			/>
			<line
				x1={pencilTipX - 28}
				y1={pencilY}
				x2={pencilTipX - 8}
				y2={pencilY}
				stroke="var(--w-accent-err)"
				stroke-width="3"
			/>
			<!-- Грифель карандаша, рисующий прямо на дощечке -->
			<polygon
				points={`${pencilTipX - 8},${pencilY - 3} ${pencilTipX},${pencilY} ${pencilTipX - 8},${pencilY + 3}`}
				fill="#fff"
			/>
			<circle
				cx={pencilTipX}
				cy={pencilY}
				r="4"
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="1.5"
			/>

			<text x="195" y="224" text-anchor="middle" fill="#fca5a5" font-size="8.5">
				Пружина и карандаш (P)
			</text>

			<!-- Телеметрия внизу слева -->
			<text x="108" y="244" text-anchor="middle" fill="var(--w-text-main)" font-size="9.5" font-weight="600">
				V = {curState.v.toFixed(2)} л  |  P = {curState.p.toFixed(2)} атм
			</text>
			<text x="108" y="260" text-anchor="middle" fill="var(--w-text-dim)" font-size="8.5">
				(оси перевёрнуты: V вниз, P вправо)
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{statusInfo.title}.</b> {statusInfo.desc}
		</div>
	</div>
</div>
