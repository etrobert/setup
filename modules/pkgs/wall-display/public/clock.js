const time = document.getElementById("time");
const date = document.getElementById("date");

const tick = () => {
  const now = new Date();
  time.textContent = now.toLocaleTimeString("en-GB", {
    hour: "2-digit",
    minute: "2-digit",
  });
  date.textContent = now.toLocaleDateString("en-GB", {
    weekday: "long",
    day: "numeric",
    month: "long",
  });
};

tick();
setInterval(tick, 1000);
