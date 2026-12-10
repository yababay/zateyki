<script>
	import '#lib/styles/widget.scss';

	// Начальные параметры: утюг и подставка с одинаковой теплоёмкостью C = 100 Дж/К
	// При T_iron = 500 K и T_stand = 300 K передача 1000 Дж меняет температуры на ±10 K,
	// а начальный прирост энтропии равен -1000/500 + 1000/300 = +1.33 Дж/К (как в тексте!)
	const C = 100; // Дж/К
	const T_MIN = 300; // 27 °C
	const T_MAX = 500; // 227 °C

	let tIron = $state(500);
	let tStand = $state(300);
	let pluggedIn = $state(false);
	let isRunning = $state(false);

	// История для мини-графика энтропии и энергии
	let history = $state([{ e: (500 + 300) * C, s: 0 }]);

	const W = 640;
	const H = 290;

	// Базовый уровень энтропии при T_MIN = 300 K для обоих тел
	const S_BASE = 2 * C * Math.log(T_MIN);

	let sim = $derived.by(() => {
		const eIron = C * tIron;
		const eStand = C * tStand;
		const eTotal = eIron + eStand;

		// Точная термодинамическая энтропия S = C * ln(T) относительно состояния 300 K
		const sIron = C * Math.log(tIron / T_MIN);
		const sStand = C * Math.log(tStand / T_MIN);
		const sTotal = +(sIron + sStand).toFixed(2);

		// Максимальная энтропия для текущей полной энергии (когда T_iron == T_stand == T_eq)
		const tEq = (tIron + tStand) / 2;
		const sMax = +(2 * C * Math.log(tEq / T_MIN)).toFixed(2);

		const deltaT = tIron - tStand;
		const isEquilibrium = !pluggedIn && Math.abs(deltaT) < 0.5;

		// Нормировка прогресса температуры для цвета (0..1)
		const ironHeat = Math.min(1, Math.max(0, (tIron - T_MIN) / (T_MAX - T_MIN)));
		const standHeat = Math.min(1, Math.max(0, (tStand - T_MIN) / (T_MAX - T_MIN)));

		// Координаты для графика справа (область 220 x 110)
		const pts = history.slice(-60);
		const sCeiling = Math.max(25, sMax * 1.15);
		const eCeiling = 2 * C * T_MAX * 1.1;

		const sPath = pts
			.map((p, idx) => {
				const x = pts.length > 1 ? (idx / (pts.length - 1)) * 210 : 0;
				const y = 104 - Math.min(100, (p.s / sCeiling) * 96);
				return `${idx === 0 ? 'M' : 'L'} ${x.toFixed(1)},${y.toFixed(1)}`;
			})
			.join(' ');

		const ePath = pts
			.map((p, idx) => {
				const x = pts.length > 1 ? (idx / (pts.length - 1)) * 210 : 0;
				const y = 104 - Math.min(100, (p.e / eCeiling) * 96);
				return `${idx === 0 ? 'M' : 'L'} ${x.toFixed(1)},${y.toFixed(1)}`;
			})
			.join(' ');

		return {
			tIronC: Math.round(tIron - 273),
			tStandC: Math.round(tStand - 273),
			eTotalKJ: (eTotal / 1000).toFixed(1),
			sTotal,
			sMax,
			deltaT,
			isEquilibrium,
			ironHeat,
			standHeat,
			sPath,
			ePath
		};
	});

	function recordPoint() {
		const e = C * (tIron + tStand);
		const s = C * (Math.log(tIron / T_MIN) + Math.log(tStand / T_MIN));
		history = [...history.slice(-59), { e, s }];
	}

	function togglePlug() {
		pluggedIn = !pluggedIn;
		isRunning = true;
	}

	function stepHeatTransfer() {
		pluggedIn = false;
		isRunning = false;
		if (tIron - tStand <= 0.5) return;

		// Передаём порцию тепла ΔQ (не больше половины разности температур, чтобы не перескочить равновесие)
		const maxQ = ((tIron - tStand) / 2) * C;
		const dq = Math.min(1000, maxQ);
		tIron -= dq / C;
		tStand += dq / C;
		recordPoint();
	}

	function resetCold() {
		pluggedIn = false;
		isRunning = false;
		tIron = 500;
		tStand = 300;
		history = [{ e: (500 + 300) * C, s: C * Math.log(500 / 300) }];
	}

	$effect(() => {
		if (!isRunning) return;

		let rafId;
		let last = performance.now();

		function tick(now) {
			const dt = Math.min(0.05, (now - last) / 1000);
			last = now;

			if (pluggedIn) {
				// Нагрев утюга от сети до 500 K + небольшая утечка в подставку
				if (tIron < T_MAX) {
					tIron = Math.min(T_MAX, tIron + dt * 55);
				}
				const leak = (tIron - tStand) * 0.12 * dt;
				tIron -= leak;
				tStand += leak;
				recordPoint();
				if (tIron >= T_MAX - 0.3 && tStand >= T_MAX - 1) {
					isRunning = false;
				}
			} else {
				// Самопроизвольное выравнивание температур (закон теплопроводности Ньютона)
				const diff = tIron - tStand;
				if (Math.abs(diff) > 0.2) {
					const dT = diff * 0.9 * dt;
					tIron -= dT;
					tStand += dT;
					recordPoint();
				} else {
					tIron = (tIron + tStand) / 2;
					tStand = tIron;
					recordPoint();
					isRunning = false;
				}
			}

			if (isRunning) {
				rafId = requestAnimationFrame(tick);
			}
		}

		rafId = requestAnimationFrame(tick);
		return () => cancelAnimationFrame(rafId);
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				class:active={pluggedIn}
				onclick={togglePlug}
			>
				{pluggedIn ? '🔌 Выдернуть из розетки' : '⚡ Включить в розетку'}
			</button>
			<button
				class="z-widget-btn play-btn"
				onclick={() => {
					pluggedIn = false;
					isRunning = !isRunning;
				}}
				disabled={sim.isEquilibrium && !pluggedIn}
			>
				{isRunning && !pluggedIn ? '⏸ Пауза' : '▶ Выравнивать'}
			</button>
		</div>

		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				onclick={stepHeatTransfer}
				disabled={sim.isEquilibrium}
			>
				Шаг +1000 Дж
			</button>
			<button class="z-widget-btn" onclick={resetCold}>
				Сброс (500 K / 300 K)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 {W} {H}" class="z-widget-svg">
			<!-- ==================== ЛЕВАЯ ЧАСТЬ: РОЗЕТКА, УТЮГ И ПОДСТАВКА ==================== -->
			<g transform="translate(18, 18)">
				<!-- Электрическая розетка слева -->
				<g transform="translate(0, 74)">
					<rect
						x="0"
						y="0"
						width="44"
						height="64"
						rx="8"
						fill="var(--w-bg-card)"
						stroke={pluggedIn ? 'var(--w-accent)' : 'var(--w-border-control)'}
						stroke-width="1.8"
					/>
					<circle cx="22" cy="32" r="15" fill="var(--w-bg-stage)" stroke="var(--w-border-control)" />
					<circle cx="16" cy="32" r="2.5" fill="var(--w-text-dim)" />
					<circle cx="28" cy="32" r="2.5" fill="var(--w-text-dim)" />
					<text x="22" y="-7" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
						220 В
					</text>
				</g>

				<!-- Шнур и вилка (подключаются к розетке при pluggedIn) -->
				<path
					d={pluggedIn
						? 'M 32,106 C 68,106 72,132 104,132'
						: 'M 64,138 C 82,138 86,132 104,132'}
					fill="none"
					stroke={pluggedIn ? 'var(--w-accent)' : 'var(--w-text-muted)'}
					stroke-width="3"
					stroke-linecap="round"
				/>
				<!-- Вилка -->
				<g transform={pluggedIn ? 'translate(28, 98)' : 'translate(54, 130)'}>
					<rect x="0" y="0" width="16" height="16" rx="3" fill="var(--w-text-main)" />
					<line x1="-7" y1="5" x2="0" y2="5" stroke="var(--w-text-muted)" stroke-width="2" />
					<line x1="-7" y1="11" x2="0" y2="11" stroke="var(--w-text-muted)" stroke-width="2" />
				</g>

				<!-- Поток энергии из розетки при нагреве -->
				{#if pluggedIn}
					<text x="68" y="96" fill="var(--w-accent)" font-size="9.5" font-weight="700" text-anchor="middle">
						+ΔE из сети
					</text>
				{/if}

				<!-- УТЮГ (стоит на подставке, носик смотрит вправо) -->
				<g transform="translate(104, 72)">
					<!-- Ручка утюга -->
					<path
						d="M 18,46 L 28,14 L 106,14 L 122,46"
						fill="none"
						stroke="var(--w-text-muted)"
						stroke-width="8"
						stroke-linejoin="round"
						stroke-linecap="round"
					/>
					<!-- Корпус утюга -->
					<path
						d="M 4,46 L 136,46 L 176,78 L 4,78 Z"
						fill="var(--w-bg-btn)"
						stroke={sim.ironHeat > 0.45 ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
						stroke-width="2"
					/>
					<!-- Подошва утюга (нагревается ярче всего) -->
					<rect
						x="2"
						y="78"
						width="176"
						height="10"
						rx="3"
						fill={sim.ironHeat > 0.45 ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
						opacity={0.35 + sim.ironHeat * 0.65}
					/>

					<!-- Спираль нагрева внутри корпуса при включении в сеть -->
					{#if pluggedIn}
						<path
							d="M 24,64 L 34,56 L 44,68 L 54,56 L 64,68 L 74,56 L 84,68 L 94,56 L 104,64"
							fill="none"
							stroke="var(--w-accent)"
							stroke-width="2.2"
						/>
					{/if}

					<text x="76" y="66" fill="var(--w-text-main)" font-size="11" font-weight="700" text-anchor="middle">
						Утюг: {Math.round(tIron)} K ({sim.tIronC > 0 ? `+${sim.tIronC}` : sim.tIronC} °C)
					</text>
				</g>

				<!-- Стрелки потока тепла ΔQ от горячего утюга к холодной подставке -->
				{#if sim.deltaT > 1}
					<g transform="translate(142, 162)" opacity={Math.min(1, sim.deltaT / 80)}>
						<line x1="0" y1="0" x2="0" y2="16" stroke="var(--w-accent-err)" stroke-width="2.2" />
						<polygon points="-4,13 4,13 0,19" fill="var(--w-accent-err)" />

						<line x1="48" y1="0" x2="48" y2="16" stroke="var(--w-accent-err)" stroke-width="2.2" />
						<polygon points="44,13 52,13 48,19" fill="var(--w-accent-err)" />

						<line x1="96" y1="0" x2="96" y2="16" stroke="var(--w-accent-err)" stroke-width="2.2" />
						<polygon points="92,13 100,13 96,19" fill="var(--w-accent-err)" />

						<text x="112" y="13" fill="var(--w-accent-err)" font-size="9.5" font-weight="700">
							ΔQ
						</text>
					</g>
				{/if}

				<!-- МЕТАЛЛИЧЕСКАЯ ПОДСТАВКА (внизу) -->
				<g transform="translate(96, 184)">
					<rect
						x="0"
						y="0"
						width="196"
						height="32"
						rx="5"
						fill={sim.standHeat > 0.45 ? 'var(--w-accent)' : 'var(--w-accent-cold)'}
						fill-opacity={0.18 + sim.standHeat * 0.35}
						stroke={sim.standHeat > 0.45 ? 'var(--w-accent)' : 'var(--w-accent-cold)'}
						stroke-width="2"
					/>
					<!-- Ножки подставки -->
					<rect x="14" y="32" width="14" height="8" rx="2" fill="var(--w-text-muted)" />
					<rect x="168" y="32" width="14" height="8" rx="2" fill="var(--w-text-muted)" />

					<text x="98" y="20" fill="var(--w-text-main)" font-size="11" font-weight="700" text-anchor="middle">
						Подставка: {Math.round(tStand)} K ({sim.tStandC > 0 ? `+${sim.tStandC}` : sim.tStandC} °C)
					</text>
				</g>

				<text x="165" y="248" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
					{pluggedIn
						? 'Открытая система: розетка закачивает новую энергию'
						: sim.isEquilibrium
							? 'Тепловое равновесие: ΔT = 0, поток тепла остановлен'
							: 'Замкнутая система: тепло течёт только вниз, от утюга к подставке'}
				</text>
			</g>

			<!-- Разделитель -->
			<line
				x1="356"
				y1="14"
				x2="356"
				y2="274"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="4 4"
			/>

			<!-- ==================== ПРАВАЯ ЧАСТЬ: БУХГАЛТЕРИЯ ЭНЕРГИИ И ЭНТРОПИИ ==================== -->
			<g transform="translate(372, 16)">
				<text x="125" y="14" fill="var(--w-text-main)" font-size="11.5" font-weight="700" text-anchor="middle">
					Бухгалтерия Клаузиуса
				</text>

				<!-- Карточка 1: Полная энергия -->
				<rect x="0" y="26" width="120" height="48" rx="6" fill="var(--w-bg-card)" stroke="var(--w-border-control)" />
				<text x="10" y="43" fill="var(--w-text-muted)" font-size="9.5">
					Полная энергия E
				</text>
				<text x="10" y="63" fill="var(--w-accent-cold)" font-size="13" font-weight="700">
					{sim.eTotalKJ} кДж
				</text>

				<!-- Карточка 2: Общая энтропия -->
				<rect x="130" y="26" width="120" height="48" rx="6" fill="var(--w-bg-card)" stroke="var(--w-border-control)" />
				<text x="140" y="43" fill="var(--w-text-muted)" font-size="9.5">
					Прирост энтропии ΔS
				</text>
				<text x="140" y="63" fill="var(--w-accent)" font-size="13" font-weight="700">
					+{sim.sTotal} Дж/К
				</text>

				<!-- Мини-график эволюции E и S во времени -->
				<g transform="translate(16, 94)">
					<rect x="0" y="0" width="220" height="112" rx="4" fill="var(--w-bg-stage)" stroke="var(--w-border-control)" />

					<!-- Оси -->
					<line x1="6" y1="104" x2="214" y2="104" stroke="var(--w-border-control)" stroke-width="1" />
					<line x1="6" y1="8" x2="6" y2="104" stroke="var(--w-border-control)" stroke-width="1" />

					<!-- Линия полной энергии (синяя — ровная, пока вилка вынута) -->
					<path
						d={sim.ePath}
						fill="none"
						stroke="var(--w-accent-cold)"
						stroke-width="2"
						stroke-dasharray="5 3"
					/>

					<!-- Кривая суммарной энтропии (янтарная — неуклонно растёт до плато) -->
					<path
						d={sim.sPath}
						fill="none"
						stroke="var(--w-accent)"
						stroke-width="2.4"
					/>

					<!-- Легенда внутри графика -->
					<text x="14" y="20" fill="var(--w-accent-cold)" font-size="9" font-weight="700">
						— Энергия E (сохраняется)
					</text>
					<text x="14" y="34" fill="var(--w-accent)" font-size="9" font-weight="700">
						— Энтропия S (растёт до плато)
					</text>
				</g>

				<text x="125" y="226" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
					Максимум энтропии для этой энергии: +{sim.sMax} Дж/К
				</text>
				<text x="125" y="242" fill="var(--w-text-dim)" font-size="9" text-anchor="middle">
					(наступает при T_утюга = T_подставки)
				</text>
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if pluggedIn}
				Утюг включён в сеть: внешнее электричество разогревает подошву и вновь создаёт температурный перепад (<b>ΔT = {Math.round(sim.deltaT)} K</b>).
			{:else if sim.isEquilibrium}
				Утюг и подставка сравнялись на <b>{Math.round(tIron)} K</b>. Энергия никуда не делась (<b>{sim.eTotalKJ} кДж</b>), но энтропия достигла максимума — наступила локальная «тепловая смерть».
			{:else}
				Вилка вынута: каждый джоуль, ушедший из утюга, попадает в подставку (<b>E = const</b>), но суммарная энтропия неуклонно растёт (<b>+{sim.sTotal} Дж/К</b>).
			{/if}
		</span>
	</div>
</div>

