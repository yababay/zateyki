<script>
	import '#lib/styles/widget.scss';
	import { onMount } from 'svelte';

	let proc = $state('isotherm'); // 'isochore' | 'isobar' | 'isotherm' | 'adiabat' | 'carnot'
	let playing = $state(true);
	let t = $state(0); // 0..1

	onMount(() => {
		let raf;
		let last = performance.now();

		const loop = (now) => {
			const dt = Math.min(0.05, (now - last) / 1000);
			last = now;
			if (playing) {
				t = (t + dt * 0.25) % 1;
			}
			raf = requestAnimationFrame(loop);
		};

		raf = requestAnimationFrame(loop);
		return () => cancelAnimationFrame(raf);
	});

	const selectProc = (p) => {
		proc = p;
		t = 0;
	};

	// Координатная сетка белого графика (область x: 52..348, y: 245..25)
	// V от 0.5 до 3.5 (шаг сетки 0.5), P от 0 до 3.0 (шаг сетки 0.5)
	const mapX = (v) => 52 + ((v - 0.5) / 3.0) * 296;
	const mapY = (p) => 245 - (p / 3.0) * 220;

	const GAMMA = 1.4;

	// Вычисление точки (V, P, T_rel) для выбранного процесса
	const getState = (u, kind) => {
		// В одиночных процессах точка плавно идёт туда и обратно (0 -> 1 -> 0)
		const s = u < 0.5 ? u * 2 : (1 - u) * 2;

		if (kind === 'isochore') {
			// V = 1.6 = const, P от 0.7 до 2.5
			const v = 1.6;
			const p = 0.7 + s * 1.8;
			return { v, p, temp: p * v };
		}
		if (kind === 'isobar') {
			// P = 1.6 = const, V от 1.0 до 2.8
			const v = 1.0 + s * 1.8;
			const p = 1.6;
			return { v, p, temp: p * v };
		}
		if (kind === 'isotherm') {
			// T = const => P * V = 2.4, V от 0.95 до 2.9
			const v = 0.95 + s * 1.95;
			const p = 2.4 / v;
			return { v, p, temp: 2.4 };
		}
		if (kind === 'adiabat') {
			// Q = 0 => P * V^1.4 = 2.55, V от 0.95 до 2.85
			const v = 0.95 + s * 1.9;
			const p = 2.55 / Math.pow(v, GAMMA);
			return { v, p, temp: p * v };
		}

		// Цикл Карно: 4 участка по 0.25
		if (u < 0.25) {
			const k = u / 0.25;
			const v = 1.0 + k * 0.85;
			const p = 2.6 / v;
			return { v, p, temp: 2.6 };
		}
		if (u < 0.5) {
			const k = (u - 0.25) / 0.25;
			const v = 1.85 + k * 1.05;
			const p = (2.6 / 1.85) * Math.pow(1.85 / v, GAMMA);
			return { v, p, temp: p * v };
		}
		if (u < 0.75) {
			const k = (u - 0.5) / 0.25;
			const v = 2.9 - k * 1.32;
			const p = 1.8 / v;
			return { v, p, temp: 1.8 };
		}
		const k = (u - 0.75) / 0.25;
		const v = 1.58 - k * 0.58;
		const p = (1.8 / 1.58) * Math.pow(1.58 / v, GAMMA);
		return { v, p, temp: p * v };
	};

	const cur = $derived(getState(t, proc));
	const dotX = $derived(mapX(cur.v));
	const dotY = $derived(mapY(cur.p));

	// Построение основной кривой на белом графике
	const mainCurvePath = $derived.by(() => {
		const pts = [];
		const steps = 80;
		if (proc === 'carnot') {
			for (let i = 0; i <= steps; i++) {
				const st = getState(i / steps, 'carnot');
				pts.push(`${i === 0 ? 'M' : 'L'} ${mapX(st.v).toFixed(1)} ${mapY(st.p).toFixed(1)}`);
			}
			return pts.join(' ') + ' Z';
		}
		for (let i = 0; i <= steps; i++) {
			const st = getState((i / steps) * 0.5, proc);
			pts.push(`${i === 0 ? 'M' : 'L'} ${mapX(st.v).toFixed(1)} ${mapY(st.p).toFixed(1)}`);
		}
		return pts.join(' ');
	});

	// Опорная пунктирная изотерма для сравнения при показе адиабаты
	const refIsothermPath = $derived.by(() => {
		const pts = [];
		for (let i = 0; i <= 50; i++) {
			const v = 0.95 + (i / 50) * 1.9;
			const p = 2.45 / v;
			pts.push(`${i === 0 ? 'M' : 'L'} ${mapX(v).toFixed(1)} ${mapY(p).toFixed(1)}`);
		}
		return pts.join(' ');
	});

	// Вертикальные и горизонтальные линии сетки
	const vGrid = [1.0, 1.5, 2.0, 2.5, 3.0, 3.5];
	const pGrid = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0];

	// Высота поршня в контрольном цилиндре справа (y дна = 225)
	const cylPistonY = $derived(205 - ((cur.v - 0.8) / 2.3) * 115);

	// Цвет газа по относительной температуре (от синего к красному)
	const gasFill = $derived.by(() => {
		const ratio = Math.max(0, Math.min(1, (cur.temp - 1.1) / 2.6));
		const r = Math.round(56 + ratio * (239 - 56));
		const g = Math.round(189 + ratio * (68 - 189));
		const b = Math.round(248 + ratio * (68 - 248));
		return `rgba(${r}, ${g}, ${b}, 0.32)`;
	});

	const meta = $derived.by(() => {
		if (proc === 'isochore') {
			return {
				title: 'Изохора (V = const — постоянный объём)',
				formula: 'p / T = const',
				color: '#2563eb',
				desc: 'Поршень намертво застопорен: объём не меняется, и газ не совершает механической работы (A = 0). Всё подведённое тепло идёт только на разгон молекул и рост давления.'
			};
		}
		if (proc === 'isobar') {
			return {
				title: 'Изобара (p = const — постоянное давление)',
				formula: 'V / T = const',
				color: '#059669',
				desc: 'Поршень свободно ходит под постоянным внешним грузом. При нагреве газ расширяется и поднимает груз — часть тепла превращается в полезную работу (прямоугольник под линией).'
			};
		}
		if (proc === 'isotherm') {
			return {
				title: 'Изотерма (T = const — постоянная температура)',
				formula: 'p · V = const',
				color: '#d97706',
				desc: 'Цилиндр стоит в термостате: сжимаем и расширяем газ медленно, чтобы температура не менялась. Давление обратно пропорционально объёму — на графике получается плавная гипербола.'
			};
		}
		if (proc === 'adiabat') {
			return {
				title: 'Адиабата (Q = 0 — без теплообмена со средой)',
				formula: 'p · Vᵞ = const',
				color: '#dc2626',
				desc: 'Цилиндр укутан в идеальный термос: при сжатии тепло не уходит наружу, газ раскаляется сам от работы поршня, поэтому кривая давления взмывает круче пунктирной изотермы!'
			};
		}
		return {
			title: 'Цикл Карно (две изотермы + две адиабаты)',
			formula: 'η = 1 − T₂ / T₁',
			color: '#b45309',
			desc: 'Замкнутая криволинейная трапеция, собранная из пологих изотерм и крутых адиабат. Заштрихованная площадь внутри неё — чистая механическая работа за один цикл.'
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
				{playing ? '⏸' : '▶'}
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={proc === 'isochore'}
				onclick={() => selectProc('isochore')}
			>
				Изохора (V=const)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={proc === 'isobar'}
				onclick={() => selectProc('isobar')}
			>
				Изобара (p=const)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={proc === 'isotherm'}
				onclick={() => selectProc('isotherm')}
			>
				Изотерма (T=const)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={proc === 'adiabat'}
				onclick={() => selectProc('adiabat')}
			>
				Адиабата (Q=0)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={proc === 'carnot'}
				onclick={() => selectProc('carnot')}
			>
				Цикл Карно
			</button>
		</div>
	</div>

	<div class="z-widget-stage split-2">
		<!-- Левая панель: классический белый график с координатной сеткой -->
		<svg class="z-widget-svg" viewBox="0 0 380 280" aria-label="Классическая pV-диаграмма на белом фоне">
			<!-- Белый лист миллиметровки -->
			<rect x="8" y="8" width="364" height="264" rx="6" fill="#ffffff" />

			<!-- Сетка по вертикали (V) -->
			{#each vGrid as vg}
				<line
					x1={mapX(vg)}
					y1="25"
					x2={mapX(vg)}
					y2="245"
					stroke="#e2e8f0"
					stroke-width="1"
				/>
				<text x={mapX(vg)} y="257" text-anchor="middle" fill="#64748b" font-size="8.5">
					{vg.toFixed(1)}
				</text>
			{/each}

			<!-- Сетка по горизонтали (P) -->
			{#each pGrid as pg}
				<line
					x1="52"
					y1={mapY(pg)}
					x2="348"
					y2={mapY(pg)}
					stroke="#e2e8f0"
					stroke-width="1"
				/>
				<text x="46" y={mapY(pg) + 3} text-anchor="end" fill="#64748b" font-size="8.5">
					{pg.toFixed(1)}
				</text>
			{/each}

			<!-- Главные оси P и V -->
			<line x1="52" y1="245" x2="354" y2="245" stroke="#1e293b" stroke-width="1.8" />
			<line x1="52" y1="245" x2="52" y2="20" stroke="#1e293b" stroke-width="1.8" />

			<text x="358" y="248" fill="#0f172a" font-size="11" font-weight="700">V</text>
			<text x="42" y="22" fill="#0f172a" font-size="11" font-weight="700">p</text>

			<!-- Вспомогательная пунктирная изотерма в режиме адиабаты -->
			{#if proc === 'adiabat'}
				<path
					d={refIsothermPath}
					fill="none"
					stroke="#94a3b8"
					stroke-width="1.5"
					stroke-dasharray="4 3"
				/>
				<text x="242" y="136" fill="#64748b" font-size="8.5">
					Изотерма (положе)
				</text>
			{/if}

			<!-- Основная линия процесса или петля Карно -->
			<path
				d={mainCurvePath}
				fill={proc === 'carnot' ? 'rgba(245, 158, 11, 0.18)' : 'none'}
				stroke={meta.color}
				stroke-width="2.8"
			/>

			<!-- Проекции и текущая точка состояния -->
			<line
				x1={dotX}
				y1={dotY}
				x2={dotX}
				y2="245"
				stroke="#94a3b8"
				stroke-dasharray="3 3"
			/>
			<line
				x1="52"
				y1={dotY}
				x2={dotX}
				y2={dotY}
				stroke="#94a3b8"
				stroke-dasharray="3 3"
			/>
			<circle
				cx={dotX}
				cy={dotY}
				r="5.5"
				fill="#ffffff"
				stroke={meta.color}
				stroke-width="2.8"
			/>

			<!-- Формула в углу белого листа -->
			<rect x="218" y="24" width="126" height="24" rx="4" fill="#f8fafc" stroke="#cbd5e1" />
			<text x="281" y="39" text-anchor="middle" fill="#0f172a" font-size="10" font-weight="700">
				{meta.formula}
			</text>
		</svg>

		<!-- Правая панель: что происходит с физическим цилиндром -->
		<svg class="z-widget-svg" viewBox="0 0 240 280" aria-label="Физический цилиндр в выбранном процессе">
			<text x="120" y="26" text-anchor="middle" fill="var(--w-text-main)" font-size="10.5" font-weight="600">
				Что происходит с газом
			</text>

			<!-- Термоизоляция стенок при адиабате -->
			{#if proc === 'adiabat'}
				<rect
					x="68"
					y="72"
					width="104"
					height="162"
					rx="6"
					fill="none"
					stroke="var(--w-accent)"
					stroke-width="2"
					stroke-dasharray="5 3"
				/>
				<text x="120" y="64" text-anchor="middle" fill="var(--w-accent)" font-size="8.5">
					Теплоизоляция (Q = 0)
				</text>
			{/if}

			<!-- Рабочий газ внутри цилиндра -->
			<rect
				x="76"
				y={cylPistonY}
				width="88"
				height={225 - cylPistonY}
				fill={gasFill}
			/>

			<!-- Стенки цилиндра -->
			<path
				d="M 75 76 L 75 226 L 165 226 L 165 76"
				fill="none"
				stroke="var(--w-text-body)"
				stroke-width="3"
			/>

			<!-- Стопоры поршня в режиме изохоры -->
			{#if proc === 'isochore'}
				<rect x="66" y={cylPistonY - 18} width="12" height="22" fill="var(--w-accent-err)" rx="2" />
				<rect x="162" y={cylPistonY - 18} width="12" height="22" fill="var(--w-accent-err)" rx="2" />
				<text x="120" y="64" text-anchor="middle" fill="#fca5a5" font-size="8.5">
					Поршень застопорен (V = const)
				</text>
			{/if}

			<!-- Поршень и шток -->
			<rect
				x="76"
				y={cylPistonY - 14}
				width="88"
				height="14"
				rx="2"
				fill="var(--w-text-muted)"
				stroke="var(--w-text-main)"
				stroke-width="1.2"
			/>
			<line
				x1="120"
				y1={cylPistonY - 14}
				x2="120"
				y2={cylPistonY - 46}
				stroke="var(--w-text-main)"
				stroke-width="4"
			/>

			<!-- Показания приборов -->
			<text x="120" y="246" text-anchor="middle" fill="var(--w-text-main)" font-size="9.5" font-weight="600">
				V = {cur.v.toFixed(2)} л  |  p = {cur.p.toFixed(2)} атм
			</text>
			<text x="120" y="262" text-anchor="middle" fill="var(--w-text-muted)" font-size="9">
				T ≈ {Math.round(cur.temp * 180)} K
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>{meta.title}.</b> {meta.desc}
		</div>
	</div>
</div>
