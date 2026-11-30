<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	// Базовая геометрия (в см, масштаб 1 см = 7 px)
	const C_CM = 15; // половина базы между узелками (30 / 2)
	const L0_CM = 50; // исходная свободная длина нити (r1 + r2 = 50 см)
	const SCALE = 7;

	const cx = C_CM * SCALE; // 105 px

	// Количество совершённых оборотов (0 .. 6)
	let turns = $state(0);
	let phaseAngle = $state(-Math.PI / 2); // положение карандаша на текущем витке
	let isPlaying = $state(false);
	let animId = null;

	// Параметры формы в зависимости от числа витков (0 .. 6)
	let model = $derived.by(() => {
		const t = Math.min(6, Math.max(0, turns));
		// Коэффициент "т-образности" (0 -> эллипс, 1 -> предельная Т-форма)
		const k = Math.min(1, t / 5.5);

		// Свободный радиус ножки буквы Т (от 20 см при t=0 до 6.5 см при t=6)
		const freeRadiusCm = 20 * (1 - 0.68 * k);
		const freeRadiusPx = freeRadiusCm * SCALE;

		// Полуширина зоны скольжения точки схождения вдоль планки (до cx * 0.88)
		const stemHalfPx = cx * 0.88 * Math.pow(k, 0.75);

		// Положение карандаша: от эллипса к прямоугольнику со скруглёнными торцами
		let px = 0;
		let py = 0;

		if (k < 0.05) {
			const rx = 25 * SCALE;
			const ry = 20 * SCALE;
			px = rx * Math.cos(phaseAngle);
			py = ry * Math.sin(phaseAngle);
		} else {
			const cosA = Math.cos(phaseAngle);
			const sinA = Math.sin(phaseAngle);
			const ellipseX = (25 * SCALE * (1 - k) + (stemHalfPx + freeRadiusPx) * k) * cosA;
			const stadiumX =
				stemHalfPx * Math.sign(cosA) * Math.min(1, Math.abs(cosA) * 2.2) +
				freeRadiusPx * cosA;
			const stadiumY = freeRadiusPx * sinA;

			px = ellipseX * (1 - k) + stadiumX * k;
			py = stadiumY;
		}

		// Точка на оси планки, где красная и синяя нити сходятся в скрученную ножку буквы Т
		const exitX = Math.max(-stemHalfPx, Math.min(stemHalfPx, px * 0.85));

		// Построение двойной спирали ("барашков" / перехлёстов) на ножке от (exitX, 0) до (px, py)
		// Количество полуволн (перехлёстов) растёт пропорционально числу оборотов t!
		const twistCount = Math.floor(t * 1.6); // до ~9 перехлёстов на 6-м витке
		let blueStemPath = '';
		let redStemPath = '';
		let crossDots = [];

		const dx = px - exitX;
		const dy = py - 0;
		const len = Math.hypot(dx, dy);

		if (len > 1 && twistCount > 0) {
			const ux = dx / len;
			const uy = dy / len;
			// Нормаль к ножке буквы Т для синусоидальной косички
			const nx = -uy;
			const ny = ux;
			const amp = Math.min(4.2, 2.2 + t * 0.35);
			const steps = Math.max(24, twistCount * 14);

			for (let i = 0; i <= steps; i++) {
				const s = i / steps; // 0 (на планке) -> 1 (у карандаша)
				// Огибающая сужается у самого карандаша и у основания планки
				const env = Math.sin(s * Math.PI);
				const wave = Math.sin(s * twistCount * Math.PI) * amp * env;

				const bx = exitX + dx * s + nx * wave;
				const by = dy * s + ny * wave;
				const rx = exitX + dx * s - nx * wave;
				const ry = dy * s - ny * wave;

				blueStemPath += i === 0 ? `M ${bx.toFixed(1)} ${by.toFixed(1)}` : ` L ${bx.toFixed(1)} ${by.toFixed(1)}`;
				redStemPath += i === 0 ? `M ${rx.toFixed(1)} ${ry.toFixed(1)}` : ` L ${rx.toFixed(1)} ${ry.toFixed(1)}`;
			}

			// Точки перехлёстов (узлы пересечения) вдоль ножки буквы Т
			for (let c = 1; c < twistCount; c++) {
				const s = c / twistCount;
				crossDots.push({
					x: exitX + dx * s,
					y: dy * s
				});
			}
		}

		const remainingLenCm = Math.max(13, L0_CM - 37 * Math.pow(k, 0.85));
		const tensionPct = Math.min(99, Math.round(Math.pow(t / 6, 1.15) * 96));

		return {
			t,
			k,
			px,
			py,
			exitX,
			freeRadiusPx,
			stemHalfPx,
			twistCount,
			blueStemPath,
			redStemPath,
			crossDots,
			remainingLenCm,
			tensionPct
		};
	});

	// Замкнутый контур текущей траектории
	let currentOrbitPath = $derived.by(() => {
		const k = model.k;
		const steps = 120;
		let d = '';
		for (let i = 0; i <= steps; i++) {
			const a = (i / steps) * Math.PI * 2;
			const cosA = Math.cos(a);
			const sinA = Math.sin(a);

			let x, y;
			if (k < 0.05) {
				x = 25 * SCALE * cosA;
				y = 20 * SCALE * sinA;
			} else {
				const ellipseX = (25 * SCALE * (1 - k) + (model.stemHalfPx + model.freeRadiusPx) * k) * cosA;
				const stadiumX =
					model.stemHalfPx * Math.sign(cosA) * Math.min(1, Math.abs(cosA) * 2.2) +
					model.freeRadiusPx * cosA;
				x = ellipseX * (1 - k) + stadiumX * k;
				y = model.freeRadiusPx * sinA;
			}
			d += i === 0 ? `M ${x.toFixed(1)} ${y.toFixed(1)}` : ` L ${x.toFixed(1)} ${y.toFixed(1)}`;
		}
		return d + ' Z';
	});

	function setStage(targetTurns) {
		isPlaying = false;
		turns = targetTurns;
		phaseAngle = -Math.PI / 2;
	}

	function togglePlay() {
		if (isPlaying) {
			isPlaying = false;
			return;
		}
		if (turns >= 6) {
			turns = 0;
			phaseAngle = -Math.PI / 2;
		}
		isPlaying = true;
	}

	function resetWidget() {
		isPlaying = false;
		turns = 0;
		phaseAngle = -Math.PI / 2;
	}

	$effect(() => {
		if (!isPlaying) return;
		let last = performance.now();

		function loop(now) {
			if (!isPlaying) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			const dAngle = dt * 2.8;
			phaseAngle += dAngle;
			turns = Math.min(6, turns + dAngle / (Math.PI * 2));

			if (turns >= 6) {
				turns = 6;
				isPlaying = false;
				return;
			}
			animId = requestAnimationFrame(loop);
		}
		animId = requestAnimationFrame(loop);
		return () => {
			if (animId) cancelAnimationFrame(animId);
		};
	});

	onMount(() => {
		resetWidget();
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" class:active={isPlaying} onclick={togglePlay}>
				{isPlaying ? 'Пауза' : 'Пуск'}
			</button>
			<button
				class="z-widget-btn"
				class:active={!isPlaying && model.t < 0.5}
				onclick={() => setStage(0)}
			>
				Виток 0 (Эллипс)
			</button>
			<button
				class="z-widget-btn"
				class:active={!isPlaying && model.t >= 2.5 && model.t < 4.5}
				onclick={() => setStage(3)}
			>
				Виток 3 (Сжатие)
			</button>
			<button
				class="z-widget-btn"
				class:active={!isPlaying && model.t >= 5.5}
				onclick={() => setStage(6)}
			>
				Виток 6 (Т-форма)
			</button>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			<span>Перехлёстов: <strong>{Math.max(0, model.twistCount - 1)}</strong></span>
			<span style="color: var(--w-text-dim);">|</span>
			<span style="color: var(--w-accent-err);">Напряжение: <strong>{model.tensionPct}%</strong></span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-230 -165 460 330"
			ondblclick={resetWidget}
			role="img"
			aria-label="Нарастание перехлёстов на ножке Т-образной нити и превращение эллипса в прямоугольник со скруглёнными торцами"
		>
			<!-- Поверхность стола -->
			<rect
				x="-215"
				y="-155"
				width="430"
				height="310"
				rx="6"
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border)"
				stroke-width="1"
			/>

			<!-- Оси -->
			<line x1="-200" y1="0" x2="200" y2="0" stroke="var(--w-border-control)" stroke-dasharray="4 4" />
			<line x1="0" y1="-148" x2="0" y2="148" stroke="var(--w-border-control)" stroke-dasharray="4 4" />

			<!-- Исходный эталонный эллипс (пунктир) -->
			<ellipse
				cx="0"
				cy="0"
				rx={25 * SCALE}
				ry={20 * SCALE}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="3 4"
				opacity="0.45"
			/>

			<!-- Текущая траектория карандаша (эволюционирует от эллипса к скруглённому прямоугольнику) -->
			<path
				d={currentOrbitPath}
				fill="none"
				stroke="var(--w-text-main)"
				stroke-width="2.3"
			/>

			<!-- Планка 30 см на липучке -->
			<g transform="translate(0, 0)">
				<rect
					x={-cx - 22}
					y="-10"
					width={(cx + 22) * 2}
					height="20"
					rx="3"
					fill="#292520"
					stroke="#78716c"
					stroke-width="1.2"
				/>
				{#each Array.from({ length: 25 }, (_, i) => -120 + i * 10) as tickX}
					<line
						x1={tickX}
						y1="10"
						x2={tickX}
						y2={tickX % 50 === 0 ? 3 : 6}
						stroke="#a8a29e"
						stroke-width="0.9"
					/>
				{/each}
			</g>

			<!-- НИТЬ:
			     1. Если витков почти нет (twistCount === 0), идут две свободные ветви от узелков к карандашу.
			     2. С ростом оборотов от узелков идут прямые горизонтальные плечи к точке схождения exitX,
			        а от exitX к карандашу тянется скрученная косичка ("барашки") с растущим числом перехлёстов! -->
			{#if model.twistCount === 0}
				<line
					x1={-cx}
					y1="0"
					x2={model.px}
					y2={model.py}
					stroke="var(--w-accent-cold)"
					stroke-width="2.5"
				/>
				<line
					x1={cx}
					y1="0"
					x2={model.px}
					y2={model.py}
					stroke="var(--w-accent-err)"
					stroke-width="2.5"
				/>
			{:else}
				<!-- Прямое левое плечо вдоль планки от левого узелка до точки схождения -->
				<line
					x1={-cx}
					y1="0"
					x2={model.exitX}
					y2="0"
					stroke="var(--w-accent-cold)"
					stroke-width="2.5"
				/>
				<!-- Прямое правое плечо вдоль планки от правого узелка до точки схождения -->
				<line
					x1={cx}
					y1="0"
					x2={model.exitX}
					y2="0"
					stroke="var(--w-accent-err)"
					stroke-width="2.5"
				/>

				<!-- Скрученная ножка буквы Т (синяя и красная ветви переплетаются к карандашу) -->
				<path
					d={model.blueStemPath}
					fill="none"
					stroke="var(--w-accent-cold)"
					stroke-width="2.3"
					stroke-linecap="round"
				/>
				<path
					d={model.redStemPath}
					fill="none"
					stroke="var(--w-accent-err)"
					stroke-width="2.3"
					stroke-linecap="round"
				/>

				<!-- Маркеры узлов перехлёста на ножке, ведущей к карандашу -->
				{#each model.crossDots as dot}
					<circle cx={dot.x} cy={dot.y} r="2.2" fill="#f59e0b" />
				{/each}
			{/if}

			<!-- Узелки на планке -->
			<circle cx={-cx} cy="0" r="4.5" fill="var(--w-bg-card)" stroke="var(--w-accent-cold)" stroke-width="2" />
			<circle cx={cx} cy="0" r="4.5" fill="var(--w-bg-card)" stroke="var(--w-accent-err)" stroke-width="2" />

			<!-- Подпись -->
			{#if model.twistCount > 0}
				<text
					x="0"
					y="24"
					text-anchor="middle"
					fill="var(--w-accent)"
					font-size="10"
					font-weight="600"
				>
					«Элломер»: {Math.max(0, model.twistCount - 1)} перехл. на ветви к карандашу · длина: {model.remainingLenCm.toFixed(0)} см
				</text>
			{:else}
				<text x="0" y="24" text-anchor="middle" fill="var(--w-text-muted)" font-size="10">
					Нажмите «Пуск» или выберите стадию закручивания
				</text>
			{/if}

			<!-- Карандаш -->
			<g transform={`translate(${model.px}, ${model.py})`}>
				<circle r="8" fill="#f59e0b" stroke="#b45309" stroke-width="1.5" />
				<circle r="4.8" fill="#e2d8c3" />
				<circle r="2" fill="#181613" />
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if model.t < 0.5}
				<b>Виток 0 (исходный эллипс):</b> нить ещё не перекручена, перехлёстов на ветви к карандашу нет.
			{:else if model.t < 4.5}
				<b>Рост числа перехлёстов ({model.t.toFixed(1)} витка):</b> каждый оборот добавляет виток на ветви к карандашу, укорачивая свободную длину.
			{:else}
				<b style="color: var(--w-accent-err);">Предельная Т-форма («элломер»):</b>
				перехлёсты плотно свили ветвь к карандашу, а орбита сжалась в прямоугольник со скруглёнными торцами.
			{/if}
		</span>
	</div>
</div>
