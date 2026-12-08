<script>
	import '#lib/styles/widget.scss';

	// Прогресс среза «Нашего Сейчас» снизу вверх (от 0 до 1)
	let timeSlice = $state(0.5);

	// Координаты узлов мировых линий на диаграмме (x — пространство, y — время снизу вверх)
	// y = 320 (прошлое) -> y = 40 (будущее)
	const P_START = { x: 470, y: 325 }; // Исходный электрон из прошлого
	const P_ANNIH = { x: 400, y: 120 }; // Точка разворота вспять (для нас — аннигиляция)
	const P_BORN  = { x: 240, y: 235 }; // Точка разворота в будущее (для нас — рождение пары)
	const P_END   = { x: 185, y: 35 };  // Выживший электрон улетает в будущее

	// Фотоны (строго под 45 градусов!)
	// Входящий фотон в точку P_BORN (240, 235) снизу слева: dx = 90, dy = 90
	const GAMMA_IN_START  = { x: 150, y: 325 };
	// Выходящий фотон из точки P_ANNIH (400, 120) вверх вправо: dx = 85, dy = -85
	const GAMMA_OUT_END   = { x: 485, y: 35 };

	// Текущая Y-координата горизонтальной линии «Наше Сейчас»
	let currentY = $derived(325 - timeSlice * 290);

	// Интерполяция X на отрезке по заданному Y
	function interpX(p1, p2, y) {
		const t = (y - p1.y) / (p2.y - p1.y);
		return p1.x + t * (p2.x - p1.x);
	}

	// Частицы, видимые наблюдателю в текущий момент времени currentY
	let visibleParticles = $derived.by(() => {
		const list = [];

		// 1. Ветвь А: Исходный электрон (существует от y=325 до y=120)
		if (currentY <= P_START.y && currentY >= P_ANNIH.y) {
			list.push({
				x: interpX(P_START, P_ANNIH, currentY),
				type: 'e-',
				label: 'e⁻ (исходный)'
			});
		}

		// 2. Ветвь Б: Позитрон / электрон вспять (существует между y=235 и y=120)
		if (currentY <= P_BORN.y && currentY >= P_ANNIH.y) {
			list.push({
				x: interpX(P_BORN, P_ANNIH, currentY),
				type: 'e+',
				label: 'e⁺ (позитрон)'
			});
		}

		// 3. Ветвь В: Рождённый электрон (существует от y=235 до y=35)
		if (currentY <= P_BORN.y && currentY >= P_END.y) {
			list.push({
				x: interpX(P_BORN, P_END, currentY),
				type: 'e-',
				label: 'e⁻ (рождённый)'
			});
		}

		return list;
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<label class="z-widget-group">
			<span class="z-widget-label">Ход нашего времени (ct):</span>
			<input type="range" min="0.05" max="0.95" step="0.01" bind:value={timeSlice} />
		</label>

		<div class="z-widget-group">
			<button class="z-widget-btn" onclick={() => (timeSlice = 0.15)}>1. До рождения</button>
			<button class="z-widget-btn" onclick={() => (timeSlice = 0.5)}>2. Три частицы сразу</button>
			<button class="z-widget-btn" onclick={() => (timeSlice = 0.85)}>3. После аннигиляции</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 360" class="z-widget-svg">
			<defs>
				<marker id="arrowWarm" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="5" markerHeight="5" orient="auto">
					<path d="M 0 1 L 10 5 L 0 9 z" fill="var(--w-accent)" />
				</marker>
				<marker id="arrowCold" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="5" markerHeight="5" orient="auto">
					<path d="M 0 1 L 10 5 L 0 9 z" fill="var(--w-accent-cold)" />
				</marker>
			</defs>

			<!-- Сетка пространства-времени -->
			<line x1="60" y1="335" x2="60" y2="20" stroke="var(--w-border-control)" stroke-width="1" />
			<polygon points="60,15 56,25 64,25" fill="var(--w-border-control)" />
			<text x="52" y="28" fill="var(--w-text-dim)" font-size="11" text-anchor="end">Время (ct)</text>

			<line x1="45" y1="325" x2="595" y2="325" stroke="var(--w-border-control)" stroke-width="1" />
			<text x="590" y="342" fill="var(--w-text-dim)" font-size="11" text-anchor="end">Пространство (x)</text>

			<!-- Входящий гамма-квант (под 45°) -->
			<line
				x1={GAMMA_IN_START.x}
				y1={GAMMA_IN_START.y}
				x2={P_BORN.x}
				y2={P_BORN.y}
				stroke="var(--w-text-muted)"
				stroke-width="2"
				stroke-dasharray="5 3"
			/>
			<text x="165" y="275" fill="var(--w-text-muted)" font-size="11">Гамма-квант (γ)</text>

			<!-- Выходящий гамма-квант (под 45°) -->
			<line
				x1={P_ANNIH.x}
				y1={P_ANNIH.y}
				x2={GAMMA_OUT_END.x}
				y2={GAMMA_OUT_END.y}
				stroke="var(--w-text-muted)"
				stroke-width="2"
				stroke-dasharray="5 3"
			/>
			<text x="455" y="85" fill="var(--w-text-muted)" font-size="11">Вспышка (γ)</text>

			<!-- ЕДИНАЯ МИРОВАЯ ЛИНИЯ ЭЛЕКТРОНА (Зигзаг Фейнмана) -->
			<!-- Сегмент 1: Из прошлого к точке аннигиляции (вверх) -->
			<line
				x1={P_START.x}
				y1={P_START.y}
				x2={P_ANNIH.x}
				y2={P_ANNIH.y}
				stroke="var(--w-accent)"
				stroke-width="3"
				marker-mid="url(#arrowWarm)"
			/>
			<!-- Стрелка направления вдоль траектории -->
			<polygon points="433,218 431,231 442,227" fill="var(--w-accent)" />

			<!-- Сегмент 2: Разворот вспять во времени (от P_ANNIH вниз к P_BORN!) -->
			<line
				x1={P_ANNIH.x}
				y1={P_ANNIH.y}
				x2={P_BORN.x}
				y2={P_BORN.y}
				stroke="var(--w-accent-cold)"
				stroke-width="3"
			/>
			<!-- Стрелка смотрит ВНИЗ (в прошлое!) -->
			<polygon points="316,180 329,177 322,168" fill="var(--w-accent-cold)" />

			<!-- Сегмент 3: Снова разворот в будущее (от P_BORN вверх к P_END) -->
			<line
				x1={P_BORN.x}
				y1={P_BORN.y}
				x2={P_END.x}
				y2={P_END.y}
				stroke="var(--w-accent)"
				stroke-width="3"
			/>
			<polygon points="211,130 209,143 220,139" fill="var(--w-accent)" />

			<!-- Узлы разворота (события) -->
			<circle cx={P_BORN.x} cy={P_BORN.y} r="5.5" fill="var(--w-accent-err)" />
			<text x={P_BORN.x - 10} y={P_BORN.y + 4} fill="var(--w-text-main)" font-size="11" font-weight="700" text-anchor="end">
				Рождение пары
			</text>

			<circle cx={P_ANNIH.x} cy={P_ANNIH.y} r="5.5" fill="var(--w-accent-err)" />
			<text x={P_ANNIH.x + 10} y={P_ANNIH.y + 4} fill="var(--w-text-main)" font-size="11" font-weight="700">
				Аннигиляция
			</text>

			<!-- Горизонтальная линия сканера «Наше Сейчас» -->
			<line
				x1="60"
				y1={currentY}
				x2="595"
				y2={currentY}
				stroke="var(--w-text-main)"
				stroke-width="1.5"
				stroke-dasharray="3 3"
			/>
			<text x="68" y={currentY - 6} fill="var(--w-text-main)" font-size="10" font-weight="700">
				НАШЕ «СЕЙЧАС» (Видно частиц: {visibleParticles.length})
			</text>

			<!-- Точки пересечения мировой линии с нашим «Сейчас» -->
			{#each visibleParticles as p}
				<circle
					cx={p.x}
					cy={currentY}
					r="7"
					fill={p.type === 'e+' ? 'var(--w-accent-cold)' : 'var(--w-accent)'}
					stroke="var(--w-bg-stage)"
					stroke-width="2"
				/>
				<text
					x={p.x}
					y={currentY + 20}
					fill={p.type === 'e+' ? 'var(--w-accent-cold)' : 'var(--w-accent)'}
					font-size="11"
					font-weight="700"
					text-anchor="middle"
				>
					{p.label}
				</text>
			{/each}
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			Подвигайте ползунок времени: в середине пути горизонтальная линия «сейчас» пересекает единый
			<b>зигзаг одного электрона</b> сразу в трёх точках. Нам кажется, что в комнате две отрицательные
			частицы и один позитрон, хотя на самом деле это одна частица, «нырнувшая» в прошлое.
		</span>
	</div>
</div>
