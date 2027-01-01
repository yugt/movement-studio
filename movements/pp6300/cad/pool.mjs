// A worker per core, each with its own Open CASCADE. Jobs are handled by
// worker.mjs.
import { Worker } from "node:worker_threads";
import { workerCount } from "../../../shared/cad/workers.mjs";

export function openPool({ size = workerCount({ max: 8 }) } = {}) {
  const queue = [],
    idle = [],
    workers = new Set();
  let failure;

  function fail(error) {
    failure = error;
    for (const task of queue.splice(0)) task.reject(error);
  }
  function spawn() {
    const worker = new Worker(new URL("./worker.mjs", import.meta.url));
    const seat = { worker, task: null };
    worker.on("message", ({ result, error }) => {
      const { task } = seat;
      seat.task = null;
      if (error) task.reject(Error(error));
      else task.resolve(result);
      take(seat);
    });
    worker.on("error", (error) => {
      workers.delete(worker);
      seat.task?.reject(error);
      fail(error);
    });
    workers.add(worker);
    return seat;
  }
  function take(seat) {
    seat.task = queue.shift() ?? null;
    if (seat.task) seat.worker.postMessage(seat.task.job);
    else idle.push(seat);
  }
  return {
    run(job) {
      if (failure) return Promise.reject(failure);
      return new Promise((resolve, reject) => {
        queue.push({ job, resolve, reject });
        if (idle.length) take(idle.pop());
        else if (workers.size < size) take(spawn());
      });
    },
    async close() {
      await Promise.all([...workers].map((worker) => worker.terminate()));
    },
  };
}
