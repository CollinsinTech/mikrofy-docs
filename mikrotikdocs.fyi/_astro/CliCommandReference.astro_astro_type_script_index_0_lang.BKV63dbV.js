function R(e){return/\s/.test(e)?`"${e}"`:e}function w(e){if(e.enumValues.length>0)return e.enumValues[0];if(e.defaultValue)return e.defaultValue;if(e.range&&e.range.min!==null&&e.range.max!==null)return String(e.range.min);switch(e.type){case"time":return"00:00:00";case"integer":return"0";case"boolean":return"yes";default:return`<${e.name}>`}}function q(e,t,n){const r=t??"print",d=n.filter(i=>i.isRequired&&!i.isReadOnly).map(i=>`${i.name}=${R(w(i))}`);return[e,r,...d].filter(Boolean).join(" ")}const v={requiredOnly:!1,enumOnly:!1,hasRangeOnly:!1,hideReadOnly:!1};function k(e,t){return e.filter(n=>!(t.requiredOnly&&!n.isRequired||t.enumOnly&&n.enumValues.length===0||t.hasRangeOnly&&!n.range||t.hideReadOnly&&n.isReadOnly))}function C(e,t){const n=k(e,t);return n.length===0?'<div class="cli-reference__empty">No properties match the active filters.</div>':n.map(r=>{const l=[r.isRequired?'<span class="cli-reference__badge cli-reference__badge--required">required</span>':"",r.isReadOnly?'<span class="cli-reference__badge">read-only</span>':"",r.enumValues.length>0?'<span class="cli-reference__badge">enum</span>':"",r.range?'<span class="cli-reference__badge">range</span>':"",r.defaultValue?'<span class="cli-reference__badge">default</span>':""].filter(Boolean).join(""),d=r.enumValues.length>0?r.enumValues.join(", "):"—",i=r.range?`${r.range.min??"min?"}..${r.range.max??"max?"}`:"—",m=r.warningText?`<div class="cli-reference__property-warning">${r.warningText}</div>`:"";return`
        <tr>
          <td>
            <div class="cli-reference__property-name">${r.name}</div>
            ${m}
          </td>
          <td>${r.type??"unknown"}</td>
          <td>${l||"—"}</td>
          <td>${r.defaultValue??"—"}</td>
          <td>${d}</td>
          <td>${i}</td>
        </tr>`}).join("")}function b(e,t=0){return e.flatMap(n=>[{...n,depthValue:t},...b(n.children,t+1)])}function O(e,t){return e.length===0?'<div class="cli-reference__empty">No menu paths found for this router.</div>':b(e).map(n=>`
        <button
          type="button"
          class="cli-reference__tree-node${t===n.path?" is-active":""}"
          data-path="${n.path}"
          role="treeitem"
          aria-selected="${t===n.path}"
          style="--depth:${n.depthValue}"
        >
          <span class="cli-reference__tree-label">${n.path}</span>
          ${n.hasChildren?'<span class="cli-reference__tree-count">branch</span>':""}
        </button>`).join("")}function T(e){return e.length===0?'<div class="cli-reference__empty">No matching paths, actions, properties, or enum values.</div>':e.map(t=>`
        <button type="button" class="cli-reference__search-result" data-path="${t.path}" role="option">
          <span class="cli-reference__search-kind">${t.kind}</span>
          <span class="cli-reference__search-title">${t.title}</span>
          <span class="cli-reference__search-subtitle">${t.subtitle}</span>
        </button>`).join("")}function x(e){return!e||e.menu.warnings.length===0?"":e.menu.warnings.map(t=>`<div class="cli-reference__warning cli-reference__warning--${t.level}">${t.text}</div>`).join("")}function h(e){return e.menuDetail?q(e.menuDetail.menu.path,e.selectedAction,e.menuDetail.menu.properties):""}function S(e){if(!e.menuDetail)return'<div class="cli-reference__empty">Choose a menu path or search result to inspect actions and property metadata.</div>';const{menu:t,router:n}=e.menuDetail,r=t.actions.map(l=>`<option value="${l}"${e.selectedAction===l?" selected":""}>${l}</option>`).join("");return`
    <div class="cli-reference__detail-header">
      <div>
        <p class="cli-reference__eyebrow">${n.name} · ${n.version}</p>
        <h3>${t.path}</h3>
        <p class="cli-reference__meta">Scanned ${n.scannedAt??"unknown time"} · ${n.architecture??"unknown arch"} · ${n.board??"unknown board"}</p>
      </div>
      <label class="cli-reference__action-picker">
        Template action
        <select data-role="action-select">${r}</select>
      </label>
    </div>
    ${x(e.menuDetail)}
    <div class="cli-reference__actions">${t.actions.map(l=>`<span class="cli-reference__chip">${l}</span>`).join("")}</div>
    <div class="cli-reference__template-wrap">
      <div>
        <div class="cli-reference__section-label">Command template</div>
        <code class="cli-reference__template" data-role="command-template">${h(e)}</code>
      </div>
      <button type="button" class="cli-reference__copy" data-role="copy-template">Copy template</button>
    </div>
    <div class="cli-reference__filters">
      <label><input type="checkbox" data-filter="requiredOnly" ${e.filters.requiredOnly?"checked":""}/> required only</label>
      <label><input type="checkbox" data-filter="enumOnly" ${e.filters.enumOnly?"checked":""}/> enum-backed only</label>
      <label><input type="checkbox" data-filter="hasRangeOnly" ${e.filters.hasRangeOnly?"checked":""}/> has range</label>
      <label><input type="checkbox" data-filter="hideReadOnly" ${e.filters.hideReadOnly?"checked":""}/> hide read-only</label>
    </div>
    <div class="cli-reference__table-wrap">
      <table class="cli-reference__table">
        <thead>
          <tr>
            <th>Property</th>
            <th>Type</th>
            <th>Flags</th>
            <th>Default</th>
            <th>Enum values</th>
            <th>Range</th>
          </tr>
        </thead>
        <tbody>${C(t.properties,e.filters)}</tbody>
      </table>
    </div>`}function M(e){return e?`
    <div class="cli-reference__stats-grid">
      <div><strong>${e.totals.menus}</strong><span>menus</span></div>
      <div><strong>${e.totals.actions}</strong><span>actions</span></div>
      <div><strong>${e.totals.properties}</strong><span>properties</span></div>
      <div><strong>${e.totals.enumValues}</strong><span>enum values</span></div>
      <div><strong>${e.totals.numericRanges}</strong><span>ranges</span></div>
      <div><strong>${e.totals.unknownTypes}</strong><span>unknown types</span></div>
    </div>`:'<div class="cli-reference__empty">Router summary loads after selecting a router.</div>'}async function f(e){const t=await fetch(e);if(!t.ok){const n=await t.json().catch(()=>null);throw new Error(n?.error?.message??`Request failed: ${t.status}`)}return t.json()}async function L(e){const t={selectedRouter:null,selectedPath:null,selectedAction:null,routers:[],tree:[],menuDetail:null,stats:null,searchResults:[],filters:{...v}},n=e.querySelector('[data-role="router-select"]'),r=e.querySelector('[data-role="tree"]'),l=e.querySelector('[data-role="detail"]'),d=e.querySelector('[data-role="stats"]'),i=e.querySelector('[data-role="search-input"]'),m=e.querySelector('[data-role="search-results"]'),o=e.querySelector('[data-role="status"]'),u=()=>{n.innerHTML=t.routers.map(a=>`<option value="${a.name}"${t.selectedRouter===a.name?" selected":""}>${a.name} · ${a.version}</option>`).join(""),r.innerHTML=O(t.tree,t.selectedPath),l.innerHTML=S(t),d.innerHTML=M(t.stats),m.innerHTML=T(t.searchResults)},g=async a=>{t.selectedRouter&&(t.selectedPath=a,o.textContent=`Loading ${a}...`,t.menuDetail=await f(`/api/cli/menu?router=${encodeURIComponent(t.selectedRouter)}&path=${encodeURIComponent(a)}`),t.selectedAction=t.menuDetail.menu.generatedTemplateAction,o.textContent=`Showing ${a}`,u())},_=async a=>{t.selectedRouter=a,t.menuDetail=null,t.searchResults=[],t.filters={...v},o.textContent=`Loading data for ${a}...`;const[s,c]=await Promise.all([f(`/api/cli/tree?router=${encodeURIComponent(a)}`),f(`/api/cli/stats?router=${encodeURIComponent(a)}`)]);t.tree=s.tree,t.stats=c,t.selectedPath=s.tree[0]?.path??null,u(),t.selectedPath?await g(t.selectedPath):o.textContent=`No menu paths found for ${a}.`};e.addEventListener("click",async a=>{const s=a.target,c=s.closest("[data-path]");if(s.closest('[data-role="copy-template"]')){const $=h(t);$&&(await navigator.clipboard.writeText($),o.textContent="Command template copied.");return}c&&c.dataset.path&&await g(c.dataset.path)}),e.addEventListener("change",async a=>{const s=a.target;if(s.matches('[data-role="router-select"]')){await _(s.value);return}if(s.matches('[data-role="action-select"]')){t.selectedAction=s.value;const c=e.querySelector('[data-role="command-template"]');c&&(c.textContent=h(t));return}if(s instanceof HTMLInputElement&&s.matches("[data-filter]")){const c=s.getAttribute("data-filter");t.filters[c]=s.checked,u()}}),i.addEventListener("input",async()=>{const a=i.value.trim();if(!t.selectedRouter||a.length<2){t.searchResults=[],u();return}const s=await f(`/api/cli/search?router=${encodeURIComponent(t.selectedRouter)}&q=${encodeURIComponent(a)}&limit=12`);t.searchResults=s.results,u()});const y=await f("/api/cli/routers");t.routers=y.routers,u(),t.routers.length>0?await _(t.routers[0].name):o.textContent="No RouterOS CLI datasets are available."}const p=document.querySelector("[data-cli-reference-root]");p instanceof HTMLElement&&L(p).catch(e=>{const t=p.querySelector('[data-role="status"]');t&&(t.textContent=e instanceof Error?e.message:"Failed to load CLI reference.")});
