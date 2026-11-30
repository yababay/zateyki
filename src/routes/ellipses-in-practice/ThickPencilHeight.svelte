<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	// Физические параметры из текста (в сантиметрах)
	const C_CM = 15; // половина расстояния между узелками (30 / 2)
	const R_CM = 5; // радиус толстого карандаша (диаметр 10 см)
	const L_CM = 70; // полная длина нити

	// Масштаб для SVG (1 см = 7 px)
	const SCALE = 7;
	const cx = C_CM * SCALE; // 105 px
	const rPx = R_CM * SCALE; // 35 px

	// Точные высоты центра карандаша над планкой (решение L(h) = 70 см):
	const H_OPEN_CM = 25.1; // без перехлёста (фигура-трапеция)
	const H_CROSSED_CM = 18.8; // с перехлёстом (нить закручена в петлю)

	// progress: 0 = без перехлёста (h = 25.1 см), 1 = с перехлёстом (h = 18.8 см)
	let progress = $state(0);
	let targetMode = $state('open'); // 'open' | 'crossed'
	let isAnimating = $state(false);
	let animId = null;

	let geo = $derived.by(() => {
		const hCm = H_OPEN_CM + (H_CROSSED_CM - H_OPEN_CM) * progress;
		const hPx = hCm * SCALE;

		// В экранных координатах планка внизу на y = 0, карандаш вверху на y = -hPx
		const py = -hPx;
		const f1x = -cx, f1y = 0; // левый узелок (синяя ветвь)
		const f2x = cx, f2y = 0; // правый узелок (красная ветвь)

		// Внешние касательные (при progress < 0.5) и внутренние перекрещивающиеся касательные (при progress >= 0.5)
		// Для плавной визуализации пересчитываем точки касания на окружности радиуса rPx
		const isCrossed = progress >= 0.5;

		function getTangent(fx, fy, side) {
			const dx = fx - 0;
			const dy = fy - py;
			const d = Math.hypot(dx, dy);
			const baseAngle = Math.atan2(dy, dx);
			const offset = Math.acos(Math.min(0.99, rPx / d));
			const tAngle = baseAngle + side * offset;
			return {
				tx: rPx * Math.cos(tAngle),
				ty: py + rPx * Math.sin(tAngle)
			};
		}

		// Без перехлёста: синяя (левая) касается левого края (+1), красная (правая) — правого (-1)
		// С перехлёстом: синяя (левая) уходит к правому краю (-1), красная (правая) — к левому (+1)
		const blueSide = isCrossed ? -1 : 1;
		const redSide = isCrossed ? 1 : -1;

		const blueTan = getTangent(f1x, f1y, blueSide);
		const redTan = getTangent(f2x, f2y, redSide);

		// Точка перехлёста двух прямых (при isCrossed === true)
		let crossPoint = null;
		if (isCrossed) {
			const x1 = f1x, y1 = f1y, x2 = blueTan.tx, y2 = blueTan.ty;
			const x3 = f2x, y3 = f2y, x4 = redTan.tx, y4 = redTan.ty;
			const denom = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4);
			if (Math.abs(denom) > 0.001) {
				const t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / denom;
				crossPoint = {
					x: x1 + t * (x2 - x1),
					y: y1 + t * (y2 - y1)
				};
			}
		}

		// Верхняя дуга обхвата нити вокруг толстого карандаша
		// От точки касания красной нити до точки касания синей через верхнюю макушку (0, py - rPx)
		const arcPath = `M ${redTan.tx.toFixed(2)} ${redTan.ty.toFixed(2)} A ${rPx} ${rPx} 0 ${isCrossed ? 1 : 0} 0 ${blueTan.tx.toFixed(2)} ${blueTan.ty.toFixed(2)}`;

		return {
			hCm,
			hPx,
			py,
			f1x,
			f1y,
			f2x,
			f2y,
			blueTan,
			redTan,
			isCrossed,
			crossPoint,
			arcPath,
			deltaHCm: H_OPEN_CM - hCm
		};
	});

	function setMode(mode) {
		targetMode = mode;
		const targetVal = mode === 'crossed' ? 1 : 0;
		if (Math.abs(progress - targetVal) < 0.001) return;

		if (animId) cancelAnimationFrame(animId);
		isAnimating = true;
		let last = performance.now();

		function loop(now) {
			if (!isAnimating) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			const step = dt * 1.8;
			if (targetVal > progress) {
				progress = Math.min(1, progress + step);
			} else {
				progress = Math.max(0, progress - step);
			}

			if (Math.abs(progress - targetVal) < 0.001) {
				progress = targetVal;
				isAnimating = false;
				return;
			}
			animId = requestAnimationFrame(loop);
		}
		animId = requestAnimationFrame(loop);
	}

	function resetWidget() {
		setMode('open');
	}

	onMount(() => {
		progress = 0;
		targetMode = 'open';
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Конфигурация нити (70 см):</span>
			<button
				class="z-widget-btn"
				class:active={targetMode === 'open'}
				onclick={() => setMode('open')}
			>
				Без перехлёста (трапеция)
			</button>
			<button
				class="z-widget-btn"
				class:active={targetMode === 'crossed'}
				onclick={() => setMode('crossed')}
			>
				С перехлёстом (петля)
			</button>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			<span>Высота h: <strong>{geo.hCm.toFixed(1)} см</strong></span>
			{#if geo.deltaHCm > 0.1}
				<span style="color: var(--w-accent-err); margin-left: 0.4rem;">
					(−{geo.deltaHCm.toFixed(1)} см)
				</span>
			{/if}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-230 -245 460 295"
			ondblclick={resetWidget}
			role="img"
			aria-label="Сравнение высоты натяжения 70-сантиметровой нити на 10-сантиметровом карандаше без перехлёста и с перехлёстом"
		>
			<!-- Поверхность стола -->
			<rect
				x="-215"
				y="-235"
				width="430"
				height="275"
				rx="6"
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border)"
				stroke-width="1"
			/>

			<!-- Ось симметрии -->
			<line x1="0" y1="-225" x2="0" y2="25" stroke="var(--w-border-control)" stroke-dasharray="4 4" />

			<!-- Пунктирный эталон исходной высоты (без перехлёста, h₁ = 25.1 см) -->
			<line
				x1="-140"
				y1={-H_OPEN_CM * SCALE}
				x2="165"
				y2={-H_OPEN_CM * SCALE}
				stroke="var(--w-text-dim)"
				stroke-width="1"
				stroke-dasharray="3 3"
			/>
			<text
				x="-145"
				y={-H_OPEN_CM * SCALE - 5}
				text-anchor="start"
				fill="var(--w-text-muted)"
				font-size="9.5"
			>
				Исходный уровень h₁ = 25.1 см
			</text>

			<!-- Текущий уровень центра карандаша -->
			<line
				x1="-55"
				y1={geo.py}
				x2="165"
				y2={geo.py}
				stroke={geo.isCrossed ? 'var(--w-accent-err)' : 'var(--w-accent)'}
				stroke-width="1.2"
				stroke-dasharray="3 3"
			/>

			<!-- Размерная линейка высоты справа -->
			<g transform="translate(155, 0)">
				<line
					x1="0"
					y1="0"
					x2="0"
					y2={geo.py}
					stroke={geo.isCrossed ? 'var(--w-accent-err)' : 'var(--w-accent)'}
					stroke-width="1.5"
				/>
				<line x1="-5" y1="0" x2="5" y2="0" stroke="var(--w-text-muted)" stroke-width="1.2" />
				<line
					x1="-5"
					y1={geo.py}
					x2="5"
					y2={geo.py}
					stroke={geo.isCrossed ? 'var(--w-accent-err)' : 'var(--w-accent)'}
					stroke-width="1.5"
				/>
				<text
					x="10"
					y={geo.py / 2 + 4}
					text-anchor="start"
					fill={geo.isCrossed ? 'var(--w-accent-err)' : 'var(--w-accent)'}
					font-size="11"
					font-weight="700"
				>
					h = {geo.hCm.toFixed(1)} см
				</text>
			</g>

			<!-- Планка 30 см внизу -->
			<g transform="translate(0, 0)">
				<rect
					x={-cx - 22}
					y="-10"
					width={(cx + 22) * 2}
					height="20"
					rx="3"
					fill="#292520"
					stroke="#78716c"
					stroke-width="1.3"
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
				<text x="0" y="24" text-anchor="middle" fill="var(--w-text-muted)" font-size="10">
					Расстояние между узелками: 30 см
				</text>
			</g>

			<!-- Верхняя дуга нити, огибающая 10-сантиметровый карандаш -->
			<path
				d={geo.arcPath}
				fill="none"
				stroke="#a855f7"
				stroke-width="2.8"
				stroke-linecap="round"
			/>

			<!-- СИНЕЕ ПЛЕЧО НИТИ (от левого узелка) -->
			<line
				x1={geo.f1x}
				y1={geo.f1y}
				x2={geo.blueTan.tx}
				y2={geo.blueTan.ty}
				stroke="var(--w-accent-cold)"
				stroke-width="2.8"
				stroke-linecap="round"
			/>

			<!-- КРАСНОЕ ПЛЕЧО НИТИ (от правого узелка — поверх синего при перехлёсте) -->
			<line
				x1={geo.f2x}
				y1={geo.f2y}
				x2={geo.redTan.tx}
				y2={geo.redTan.ty}
				stroke="var(--w-accent-err)"
				stroke-width="2.8"
				stroke-linecap="round"
			/>

			<!-- Узелки на планке -->
			<circle cx={geo.f1x} cy={geo.f1y} r="4.5" fill="var(--w-bg-card)" stroke="var(--w-accent-cold)" stroke-width="2" />
			<circle cx={geo.f2x} cy={geo.f2y} r="4.5" fill="var(--w-bg-card)" stroke="var(--w-accent-err)" stroke-width="2" />

			<!-- Подсветка точки перехлёста -->
			{#if geo.crossPoint}
				<g transform={`translate(${geo.crossPoint.x}, ${geo.crossPoint.y})`}>
					<circle r="8" fill="none" stroke="var(--w-accent-err)" stroke-width="1.5" stroke-dasharray="2 2" />
					<text x="-14" y="4" text-anchor="end" fill="var(--w-accent-err)" font-size="10.5" font-weight="700">
						Перехлёст!
					</text>
				</g>
			{/if}

			<!-- Толстый карандаш диаметром 10 см (R = 5 см = 35 px) -->
			<g transform={`translate(0, ${geo.py})`}>
				<!-- Внешний корпус -->
				<circle r={rPx} fill="#f59e0b" stroke="#b45309" stroke-width="2" />
				<!-- Деревянный срез -->
				<circle r={rPx * 0.68} fill="#e2d8c3" />
				<!-- Толстый графитовый стержень -->
				<circle r={rPx * 0.24} fill="#181613" />
				<!-- Размерная подпись диаметра -->
				<line x1={-rPx} y1="0" x2={rPx} y2="0" stroke="#181613" stroke-width="1" stroke-dasharray="2 2" opacity="0.6" />
				<text x="0" y="-12" text-anchor="middle" fill="#181613" font-size="9.5" font-weight="700">
					Ø 10 см
				</text>
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if !geo.isCrossed}
				<b>Без перехлёста (трапеция):</b> нить длиной 70 см свободно огибает верхнюю дугу 10-сантиметрового карандаша; высота центра h₁ = 25.1 см.
			{:else}
				<b style="color: var(--w-accent-err);">С перехлёстом (петля):</b> часть нити уходит на перекрестие и больший обхват цилиндра — высота падает до h₂ = 18.8 см (−6.3 см).
			{/if}
		</span>
	</div>
</div>
